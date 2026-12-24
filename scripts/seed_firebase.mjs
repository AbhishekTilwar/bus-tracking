import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT_DIR = path.resolve(__dirname, '..');
const require = createRequire(import.meta.url);

// Resolve firebase-admin from local node_modules or reference backend if present.
function loadFirebaseAdmin() {
  const candidates = [
    path.join(ROOT_DIR, 'node_modules/firebase-admin/lib'),
    path.join(ROOT_DIR, 'NomadMingle_refence/backend/node_modules/firebase-admin/lib'),
  ];
  for (const base of candidates) {
    if (fs.existsSync(path.join(base, 'app/index.js'))) {
      return {
        ...require(path.join(base, 'app/index.js')),
        ...require(path.join(base, 'auth/index.js')),
        ...require(path.join(base, 'firestore/index.js')),
      };
    }
  }
  throw new Error('firebase-admin not found. Install it or keep NomadMingle_refence/backend/node_modules.');
}

const { initializeApp, cert, getAuth, getFirestore, Timestamp } = loadFirebaseAdmin();

const serviceAccountPath =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ||
  path.join(ROOT_DIR, 'bus-tracking-app-baaeb-firebase-adminsdk-fbsvc-24b2d36628.json');

if (!fs.existsSync(serviceAccountPath)) {
  throw new Error(`Service account JSON not found at ${serviceAccountPath}`);
}

const sa = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
const credential = cert(sa);
const app = initializeApp({ credential });
const auth = getAuth(app);
const db = getFirestore(app);

const SCHOOL_ID = process.env.SCHOOL_ID || 'montfort_nagpur';
const BUS_ID = 'bus_04';
const CHILD_ID = 'child_aarav';

const ADMIN_EMAIL = process.env.TEST_ADMIN_EMAIL || 'admin@montfortnagpur.edu.in';
const PARENT_EMAIL = process.env.TEST_PARENT_EMAIL || 'parent@montfortnagpur.edu.in';
const DRIVER_EMAIL = process.env.TEST_DRIVER_EMAIL || 'driver@montfortnagpur.edu.in';
const TEST_PASSWORD = process.env.TEST_USER_PASSWORD || 'Montfort@2026';

// Matches packages/bus_tracking_core/lib/src/demo/nagpur_demo_route.dart
const WAYPOINTS = [
  { lat: 21.1165, lng: 79.0480, heading: 35, speed: 18, landmark: 'Montfort School Nagpur Gate' },
  { lat: 21.1210, lng: 79.0525, heading: 42, speed: 26, landmark: 'Subhash Nagar Metro' },
  { lat: 21.1268, lng: 79.0588, heading: 50, speed: 30, landmark: 'Ambazari Lake Road' },
  { lat: 21.1325, lng: 79.0642, heading: 45, speed: 28, landmark: 'Shankar Nagar Square' },
  { lat: 21.1384, lng: 79.0705, heading: 48, speed: 24, landmark: 'Dharampeth Main Road' },
  { lat: 21.1432, lng: 79.0768, heading: 60, speed: 22, landmark: 'Law College Square' },
  { lat: 21.1465, lng: 79.0835, heading: 75, speed: 25, landmark: 'Civil Lines' },
  { lat: 21.1458, lng: 79.0882, heading: 120, speed: 20, landmark: 'Zero Mile / Sitabuldi' },
  { lat: 21.1390, lng: 79.0810, heading: 215, speed: 29, landmark: 'Ramdaspeth' },
  { lat: 21.1310, lng: 79.0720, heading: 225, speed: 32, landmark: 'Bajaj Nagar' },
  { lat: 21.1235, lng: 79.0610, heading: 230, speed: 27, landmark: 'IT Park Road' },
  { lat: 21.1190, lng: 79.0530, heading: 240, speed: 19, landmark: 'Approaching Montfort School' },
  { lat: 21.1165, lng: 79.0480, heading: 240, speed: 15, landmark: 'Montfort School Nagpur Gate' },
];

function buildOneHourRoute(endTimeMs) {
  const totalMinutes = 60;
  const segments = WAYPOINTS.length - 1;
  const points = [];
  let lastSpeed = 18;
  let lastHeading = 35;

  for (let m = 0; m <= totalMinutes; m++) {
    const progress = (m / totalMinutes) * segments;
    const idx = Math.min(Math.floor(progress), segments - 1);
    const localT = progress - idx;
    const a = WAYPOINTS[idx];
    const b = WAYPOINTS[idx + 1];

    const latitude = Number((a.lat + (b.lat - a.lat) * localT).toFixed(6));
    const longitude = Number((a.lng + (b.lng - a.lng) * localT).toFixed(6));
    const updatedAt = Timestamp.fromMillis(endTimeMs - (totalMinutes - m) * 60_000);

    lastSpeed = Math.round(a.speed + (b.speed - a.speed) * localT);
    lastHeading = Math.round(a.heading + (b.heading - a.heading) * localT);
    points.push({ latitude, longitude, updatedAt });
  }

  return { points, lastSpeed, lastHeading };
}

async function ensureUser(email, password, displayName) {
  try {
    const existing = await auth.getUserByEmail(email);
    await auth.updateUser(existing.uid, { password, displayName, emailVerified: true });
    return { user: existing, created: false };
  } catch (err) {
    if (err.code !== 'auth/user-not-found') throw err;
    const created = await auth.createUser({
      email,
      password,
      displayName,
      emailVerified: true,
    });
    return { user: created, created: true };
  }
}

async function deployFirestoreRules() {
  const rulesPath = path.join(ROOT_DIR, 'firebase/firestore.rules');
  const rulesSource = fs.readFileSync(rulesPath, 'utf8');
  const tokenObj = await credential.getAccessToken();
  const headers = {
    Authorization: `Bearer ${tokenObj.access_token}`,
    'Content-Type': 'application/json',
  };

  const createRes = await fetch(
    `https://firebaserules.googleapis.com/v1/projects/${sa.project_id}/rulesets`,
    {
      method: 'POST',
      headers,
      body: JSON.stringify({
        source: {
          files: [{ name: 'firestore.rules', content: rulesSource }],
        },
      }),
    },
  );
  if (!createRes.ok) {
    throw new Error(`Failed to create ruleset (${createRes.status}): ${await createRes.text()}`);
  }
  const ruleset = await createRes.json();

  const relRes = await fetch(
    `https://firebaserules.googleapis.com/v1/projects/${sa.project_id}/releases/cloud.firestore`,
    {
      method: 'PATCH',
      headers,
      body: JSON.stringify({
        release: {
          name: `projects/${sa.project_id}/releases/cloud.firestore`,
          rulesetName: ruleset.name,
        },
      }),
    },
  );
  if (!relRes.ok) {
    throw new Error(`Failed to update Firestore rules release (${relRes.status}): ${await relRes.text()}`);
  }
  return ruleset.name;
}

async function main() {
  console.log(`==> Seeding Firebase project: ${sa.project_id} (school: ${SCHOOL_ID})`);

  const rulesetName = await deployFirestoreRules();
  console.log(`==> Deployed Firestore security rules: ${rulesetName}`);

  const { user: adminUser, created: adminCreated } = await ensureUser(
    ADMIN_EMAIL,
    TEST_PASSWORD,
    'Montfort Transport Admin',
  );
  await auth.setCustomUserClaims(adminUser.uid, { admin: true, schoolId: SCHOOL_ID });
  console.log(`==> Admin user (${adminCreated ? 'created' : 'updated'}): ${adminUser.email} [uid=${adminUser.uid}]`);

  const { user: driverUser, created: driverCreated } = await ensureUser(
    DRIVER_EMAIL,
    TEST_PASSWORD,
    'Rajesh Deshmukh',
  );
  console.log(`==> Driver user (${driverCreated ? 'created' : 'updated'}): ${driverUser.email} [uid=${driverUser.uid}]`);

  const { user: parentUser, created: parentCreated } = await ensureUser(
    PARENT_EMAIL,
    TEST_PASSWORD,
    'Priya Sharma',
  );
  console.log(`==> Parent user (${parentCreated ? 'created' : 'updated'}): ${parentUser.email} [uid=${parentUser.uid}]`);

  const nowMs = Date.now();
  const { points: routePoints, lastSpeed, lastHeading } = buildOneHourRoute(nowMs);
  const latest = routePoints[routePoints.length - 1];

  const batch = db.batch();

  batch.set(db.doc(`schools/${SCHOOL_ID}`), {
    name: 'Montfort School Nagpur',
    shortName: 'Montfort Nagpur',
    city: 'Nagpur',
    latitude: 21.1165,
    longitude: 79.0480,
    updatedAt: Timestamp.fromMillis(nowMs),
  }, { merge: true });

  batch.set(db.doc(`schools/${SCHOOL_ID}/admins/${adminUser.uid}`), {
    name: 'Montfort Transport Admin',
    email: ADMIN_EMAIL,
    schoolId: SCHOOL_ID,
    role: 'admin',
    hasAccess: true,
    updatedAt: Timestamp.fromMillis(nowMs),
  }, { merge: true });

  batch.set(db.doc(`schools/${SCHOOL_ID}/buses/${BUS_ID}`), {
    busNumber: 'MH-31-CB-0404 (Bus 04)',
    driverId: driverUser.uid,
    isActive: true,
    schoolId: SCHOOL_ID,
    routeName: 'Civil Lines - Dharampeth - Montfort School',
  });

  batch.set(db.doc(`schools/${SCHOOL_ID}/drivers/${driverUser.uid}`), {
    name: 'Rajesh Deshmukh',
    email: DRIVER_EMAIL,
    schoolId: SCHOOL_ID,
    assignedBusId: BUS_ID,
    phone: '+91 98230 11223',
    hasAccess: true,
  });

  batch.set(db.doc(`schools/${SCHOOL_ID}/parents/${parentUser.uid}`), {
    name: 'Priya Sharma',
    email: PARENT_EMAIL,
    schoolId: SCHOOL_ID,
    childrenIds: [CHILD_ID],
    authorizedBusIds: [BUS_ID],
    phone: '+91 98231 44556',
    hasAccess: true,
  });

  batch.set(db.doc(`schools/${SCHOOL_ID}/children/${CHILD_ID}`), {
    name: 'Aarav Sharma',
    grade: 'Class 5 - Section B',
    parentId: parentUser.uid,
    schoolId: SCHOOL_ID,
    busId: BUS_ID,
  });

  batch.set(db.doc(`schools/${SCHOOL_ID}/live_locations/${BUS_ID}`), {
    latitude: latest.latitude,
    longitude: latest.longitude,
    speed: lastSpeed,
    heading: lastHeading,
    updatedAt: latest.updatedAt,
    tripStatus: 'active',
    driverId: driverUser.uid,
    routePoints,
  });

  await batch.commit();

  const firstMs = routePoints[0].updatedAt.toMillis();
  const lastMs = latest.updatedAt.toMillis();
  const durationMinutes = Math.round((lastMs - firstMs) / 60_000);

  console.log(`==> Seeded 1-hour route on schools/${SCHOOL_ID}/live_locations/${BUS_ID}:`);
  console.log(`    Points: ${routePoints.length}`);
  console.log(`    Duration: ${durationMinutes} minutes`);
  console.log(`    Start: ${new Date(firstMs).toISOString()} (${routePoints[0].latitude}, ${routePoints[0].longitude})`);
  console.log(`    End:   ${new Date(lastMs).toISOString()} (${latest.latitude}, ${latest.longitude})`);
  console.log('==> Done!');
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('SEED_ERROR:', err);
    process.exit(1);
  });
