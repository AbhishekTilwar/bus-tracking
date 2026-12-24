import React, { useEffect, useMemo, useState } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import {
  Bus,
  CheckCircle2,
  Loader2,
  Lock,
  LogOut,
  MapPin,
  Plus,
  Search,
  ShieldCheck,
  ShieldOff,
  Trash2,
  UserCheck,
  Users,
  X,
} from 'lucide-react';
import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
} from 'firebase/auth';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  onSnapshot,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';
import { auth, db, provisionAuthUser, SCHOOL_ID } from './firebase.js';

const MAP_BOUNDS = {
  minLat: 21.108,
  maxLat: 21.156,
  minLng: 79.040,
  maxLng: 79.096,
};

const SCHOOL_COORDS = { lat: 21.1165, lng: 79.0480 };

function projectToSvg(lat, lng, width = 900, height = 360) {
  const x = ((lng - MAP_BOUNDS.minLng) / (MAP_BOUNDS.maxLng - MAP_BOUNDS.minLng)) * (width - 120) + 60;
  const y = height - (((lat - MAP_BOUNDS.minLat) / (MAP_BOUNDS.maxLat - MAP_BOUNDS.minLat)) * (height - 80) + 40);
  return {
    x: Math.max(24, Math.min(width - 24, x)),
    y: Math.max(24, Math.min(height - 24, y)),
  };
}

function toJsDate(ts) {
  if (!ts) return null;
  if (typeof ts.toDate === 'function') return ts.toDate();
  if (ts instanceof Date) return ts;
  const parsed = new Date(ts);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

function formatTime(ts) {
  const d = toJsDate(ts);
  if (!d) return '—';
  return d.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', second: '2-digit' });
}

function slugId(prefix, text) {
  const clean = text
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 28);
  return `${prefix}_${clean || Date.now()}`;
}

export default function App() {
  const [authReady, setAuthReady] = useState(false);
  const [user, setUser] = useState(null);
  const [adminProfile, setAdminProfile] = useState(null);
  const [loginEmail, setLoginEmail] = useState('');
  const [loginPassword, setLoginPassword] = useState('');
  const [loginError, setLoginError] = useState('');
  const [loginBusy, setLoginBusy] = useState(false);

  const [tab, setTab] = useState('overview');
  const [buses, setBuses] = useState([]);
  const [drivers, setDrivers] = useState([]);
  const [parents, setParents] = useState([]);
  const [childrenList, setChildrenList] = useState([]);
  const [liveLocations, setLiveLocations] = useState({});
  const [dataError, setDataError] = useState('');
  const [loadingData, setLoadingData] = useState(true);

  const [search, setSearch] = useState('');
  const [modalType, setModalType] = useState(null); // 'bus' | 'driver' | 'parent' | null
  const [saving, setSaving] = useState(false);
  const [formError, setFormError] = useState('');
  const [toast, setToast] = useState(null);

  const [form, setForm] = useState({
    name: '',
    email: '',
    password: '',
    existingUid: '',
    phone: '',
    childName: '',
    grade: '',
    busId: '',
    busNumber: '',
    routeName: '',
  });

  const showToast = (msg, type = 'info') => {
    setToast({ msg, type });
    setTimeout(() => setToast(null), 3500);
  };

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (nextUser) => {
      if (!nextUser) {
        setUser(null);
        setAdminProfile(null);
        setAuthReady(true);
        return;
      }

      try {
        const tokenResult = await nextUser.getIdTokenResult();
        const adminDoc = await getDoc(doc(db, 'schools', SCHOOL_ID, 'admins', nextUser.uid));
        const isAdmin = tokenResult.claims.admin === true || adminDoc.exists();

        if (!isAdmin) {
          await signOut(auth);
          setUser(null);
          setAdminProfile(null);
          setLoginError('This account does not have Transport Admin access.');
          setAuthReady(true);
          return;
        }

        setUser(nextUser);
        setAdminProfile(adminDoc.exists() ? adminDoc.data() : { name: nextUser.displayName || 'Admin', email: nextUser.email });
        setLoginError('');
      } catch (err) {
        setLoginError(`Failed to verify admin access: ${err.message}`);
        await signOut(auth);
        setUser(null);
        setAdminProfile(null);
      } finally {
        setAuthReady(true);
      }
    });

    return () => unsub();
  }, []);

  useEffect(() => {
    if (!user) return undefined;

    setLoadingData(true);
    setDataError('');

    const onErr = (label) => (err) => {
      setDataError(`Firestore sync error (${label}): ${err.message}`);
      setLoadingData(false);
    };

    const unsubs = [
      onSnapshot(
        collection(db, 'schools', SCHOOL_ID, 'buses'),
        (snap) => {
          const rows = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
          rows.sort((a, b) => (a.busNumber || a.id).localeCompare(b.busNumber || b.id));
          setBuses(rows);
          setForm((prev) => ({
            ...prev,
            busId: prev.busId && rows.some((r) => r.id === prev.busId) ? prev.busId : rows[0]?.id || '',
          }));
          setLoadingData(false);
        },
        onErr('buses'),
      ),
      onSnapshot(
        collection(db, 'schools', SCHOOL_ID, 'drivers'),
        (snap) => {
          const rows = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
          rows.sort((a, b) => (a.name || '').localeCompare(b.name || ''));
          setDrivers(rows);
        },
        onErr('drivers'),
      ),
      onSnapshot(
        collection(db, 'schools', SCHOOL_ID, 'parents'),
        (snap) => {
          const rows = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
          rows.sort((a, b) => (a.name || '').localeCompare(b.name || ''));
          setParents(rows);
        },
        onErr('parents'),
      ),
      onSnapshot(
        collection(db, 'schools', SCHOOL_ID, 'children'),
        (snap) => {
          setChildrenList(snap.docs.map((d) => ({ id: d.id, ...d.data() })));
        },
        onErr('children'),
      ),
      onSnapshot(
        collection(db, 'schools', SCHOOL_ID, 'live_locations'),
        (snap) => {
          const next = {};
          snap.docs.forEach((d) => {
            next[d.id] = { id: d.id, ...d.data() };
          });
          setLiveLocations(next);
        },
        onErr('live_locations'),
      ),
    ];

    return () => unsubs.forEach((u) => u());
  }, [user]);

  const handleLogin = async (e) => {
    e.preventDefault();
    setLoginBusy(true);
    setLoginError('');
    try {
      await signInWithEmailAndPassword(auth, loginEmail.trim(), loginPassword);
    } catch (err) {
      setLoginError(err.message || 'Sign in failed.');
    } finally {
      setLoginBusy(false);
    }
  };

  const handleLogout = async () => {
    await signOut(auth);
    setBuses([]);
    setDrivers([]);
    setParents([]);
    setChildrenList([]);
    setLiveLocations({});
  };

  const busLabel = (busId) => buses.find((b) => b.id === busId)?.busNumber || busId || 'Unassigned';

  const childrenByParent = useMemo(() => {
    const map = {};
    for (const child of childrenList) {
      if (!map[child.parentId]) map[child.parentId] = [];
      map[child.parentId].push(child);
    }
    return map;
  }, [childrenList]);

  const openModal = (type) => {
    setFormError('');
    setForm({
      name: '',
      email: '',
      password: '',
      existingUid: '',
      phone: '',
      childName: '',
      grade: '',
      busId: buses[0]?.id || '',
      busNumber: '',
      routeName: '',
    });
    setModalType(type);
  };

  const toggleDriverAccess = async (driver) => {
    const next = driver.hasAccess === false;
    try {
      await updateDoc(doc(db, 'schools', SCHOOL_ID, 'drivers', driver.id), {
        hasAccess: next,
      });
      showToast(
        next ? `Granted Driver access to ${driver.name}` : `Revoked Driver access for ${driver.name}`,
      );
    } catch (err) {
      showToast(`Failed: ${err.message}`, 'error');
    }
  };

  const toggleParentAccess = async (parent) => {
    const next = parent.hasAccess === false;
    try {
      await updateDoc(doc(db, 'schools', SCHOOL_ID, 'parents', parent.id), {
        hasAccess: next,
      });
      showToast(
        next ? `Granted Parent access to ${parent.name}` : `Revoked Parent access for ${parent.name}`,
      );
    } catch (err) {
      showToast(`Failed: ${err.message}`, 'error');
    }
  };

  const reassignDriverBus = async (driver, newBusId) => {
    try {
      const batch = writeBatch(db);
      if (driver.assignedBusId && driver.assignedBusId !== newBusId) {
        const oldBus = buses.find((b) => b.id === driver.assignedBusId);
        if (oldBus && oldBus.driverId === driver.id) {
          batch.update(doc(db, 'schools', SCHOOL_ID, 'buses', driver.assignedBusId), {
            driverId: '',
          });
        }
      }
      batch.update(doc(db, 'schools', SCHOOL_ID, 'drivers', driver.id), {
        assignedBusId: newBusId,
      });
      if (newBusId) {
        batch.update(doc(db, 'schools', SCHOOL_ID, 'buses', newBusId), {
          driverId: driver.id,
        });
      }
      await batch.commit();
      showToast(`Assigned ${driver.name} to ${busLabel(newBusId)}`);
    } catch (err) {
      showToast(`Failed to reassign bus: ${err.message}`, 'error');
    }
  };

  const reassignParentBus = async (parent, newBusId) => {
    try {
      const batch = writeBatch(db);
      batch.update(doc(db, 'schools', SCHOOL_ID, 'parents', parent.id), {
        authorizedBusIds: newBusId ? [newBusId] : [],
      });
      const linked = childrenByParent[parent.id] || [];
      for (const child of linked) {
        batch.update(doc(db, 'schools', SCHOOL_ID, 'children', child.id), {
          busId: newBusId,
        });
      }
      await batch.commit();
      showToast(`Updated ${parent.name}'s authorized bus to ${busLabel(newBusId)}`);
    } catch (err) {
      showToast(`Failed to update parent bus: ${err.message}`, 'error');
    }
  };

  const deleteBus = async (bus) => {
    if (!window.confirm(`Delete bus "${bus.busNumber}" (${bus.id}) from Firestore?`)) return;
    try {
      await deleteDoc(doc(db, 'schools', SCHOOL_ID, 'buses', bus.id));
      showToast(`Deleted bus ${bus.busNumber}`);
    } catch (err) {
      showToast(`Delete failed: ${err.message}`, 'error');
    }
  };

  const handleAddSubmit = async (e) => {
    e.preventDefault();
    setSaving(true);
    setFormError('');

    try {
      if (modalType === 'bus') {
        const busNumber = form.busNumber.trim();
        const routeName = form.routeName.trim();
        if (!busNumber || !routeName) throw new Error('Bus number and route are required.');
        const busId = slugId('bus', busNumber);
        await setDoc(doc(db, 'schools', SCHOOL_ID, 'buses', busId), {
          busNumber,
          routeName,
          driverId: '',
          isActive: true,
          schoolId: SCHOOL_ID,
        });
        showToast(`Saved bus ${busNumber} to Firestore`);
      } else if (modalType === 'driver') {
        const name = form.name.trim();
        const email = form.email.trim();
        const password = form.password;
        const phone = form.phone.trim();
        if (!name || !email) throw new Error('Driver name and email are required.');
        let uid = form.existingUid.trim();
        if (!uid) {
          if (password.length < 6) {
            throw new Error('Password must be at least 6 characters (or enter an existing Firebase Auth UID).');
          }
          uid = await provisionAuthUser(email, password);
        }

        const batch = writeBatch(db);
        batch.set(doc(db, 'schools', SCHOOL_ID, 'drivers', uid), {
          name,
          email,
          phone,
          schoolId: SCHOOL_ID,
          assignedBusId: form.busId || '',
          hasAccess: true,
        });
        if (form.busId) {
          batch.update(doc(db, 'schools', SCHOOL_ID, 'buses', form.busId), {
            driverId: uid,
          });
        }
        await batch.commit();
        showToast(`Driver ${name} saved to Firebase Auth & Firestore`);
      } else if (modalType === 'parent') {
        const name = form.name.trim();
        const email = form.email.trim();
        const password = form.password;
        const phone = form.phone.trim();
        const childName = form.childName.trim();
        const grade = form.grade.trim();
        if (!name || !email || !childName) {
          throw new Error('Parent name, email, and child name are required.');
        }

        let uid = form.existingUid.trim();
        if (!uid) {
          if (password.length < 6) {
            throw new Error('Password must be at least 6 characters (or enter an existing Firebase Auth UID).');
          }
          uid = await provisionAuthUser(email, password);
        }

        const childId = slugId('child', `${childName}_${Date.now().toString().slice(-4)}`);
        const batch = writeBatch(db);
        batch.set(doc(db, 'schools', SCHOOL_ID, 'parents', uid), {
          name,
          email,
          phone,
          schoolId: SCHOOL_ID,
          childrenIds: [childId],
          authorizedBusIds: form.busId ? [form.busId] : [],
          hasAccess: true,
        });
        batch.set(doc(db, 'schools', SCHOOL_ID, 'children', childId), {
          name: childName,
          grade: grade || 'Class 5',
          parentId: uid,
          schoolId: SCHOOL_ID,
          busId: form.busId || '',
        });
        await batch.commit();
        showToast(`Parent ${name} & child ${childName} saved to Firestore`);
      }

      setModalType(null);
    } catch (err) {
      setFormError(err.message || 'Could not save record to Firestore.');
    } finally {
      setSaving(false);
    }
  };

  const filteredDrivers = drivers.filter(
    (d) =>
      (d.name || '').toLowerCase().includes(search.toLowerCase()) ||
      (d.email || '').toLowerCase().includes(search.toLowerCase()),
  );

  const filteredParents = parents.filter((p) => {
    const linked = childrenByParent[p.id] || [];
    return (
      (p.name || '').toLowerCase().includes(search.toLowerCase()) ||
      (p.email || '').toLowerCase().includes(search.toLowerCase()) ||
      linked.some((c) => (c.name || '').toLowerCase().includes(search.toLowerCase()))
    );
  });

  const activeDriversCount = drivers.filter((d) => d.hasAccess !== false).length;
  const activeParentsCount = parents.filter((p) => p.hasAccess !== false).length;
  const liveBusEntries = Object.values(liveLocations);
  const schoolPoint = projectToSvg(SCHOOL_COORDS.lat, SCHOOL_COORDS.lng);

  if (!authReady) {
    return (
      <div className="auth-screen">
        <div className="auth-card" style={{ textAlign: 'center' }}>
          <Loader2 size={28} className="spin" style={{ color: 'var(--royal)' }} />
          <p style={{ marginTop: 12, color: 'var(--muted)', fontSize: 14 }}>Connecting to Firebase…</p>
        </div>
      </div>
    );
  }

  if (!user) {
    return (
      <div className="auth-screen">
        <motion.form
          className="auth-card"
          initial={{ opacity: 0, y: 18 }}
          animate={{ opacity: 1, y: 0 }}
          onSubmit={handleLogin}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 20 }}>
            <div className="crest">M</div>
            <div>
              <div style={{ fontWeight: 800, fontSize: 18 }}>Montfort School Nagpur</div>
              <div style={{ fontSize: 13, color: 'var(--muted)' }}>Transport Admin Console</div>
            </div>
          </div>

          <p style={{ fontSize: 13, color: 'var(--muted)', marginBottom: 18, lineHeight: 1.5 }}>
            Sign in with your school admin account to manage buses, drivers, parents, and live tracking in Firestore (<code>{SCHOOL_ID}</code>).
          </p>

          <div style={{ display: 'grid', gap: 12 }}>
            <div>
              <label className="field-label">Admin Email</label>
              <input
                className="input"
                type="email"
                required
                placeholder="admin@montfortnagpur.edu.in"
                value={loginEmail}
                onChange={(e) => setLoginEmail(e.target.value)}
              />
            </div>
            <div>
              <label className="field-label">Password</label>
              <input
                className="input"
                type="password"
                required
                placeholder="Enter your password"
                value={loginPassword}
                onChange={(e) => setLoginPassword(e.target.value)}
              />
            </div>
          </div>

          {loginError && (
            <div className="error-box" style={{ marginTop: 14 }}>
              {loginError}
            </div>
          )}

          <button
            type="submit"
            className="btn btn-primary"
            disabled={loginBusy}
            style={{ width: '100%', justifyContent: 'center', marginTop: 18, padding: '12px 16px' }}
          >
            {loginBusy ? <Loader2 size={16} className="spin" /> : <Lock size={16} />}
            {loginBusy ? 'Signing In…' : 'Sign In to Admin Console'}
          </button>
        </motion.form>
      </div>
    );
  }

  return (
    <div className="layout">
      <aside className="sidebar">
        <div className="brand">
          <div className="crest">M</div>
          <div>
            <div style={{ fontWeight: 800, fontSize: 16 }}>Montfort School</div>
            <div style={{ fontSize: 12, opacity: 0.75 }}>Nagpur • Transport Admin</div>
          </div>
        </div>

        <nav className="nav">
          {[
            { id: 'overview', label: 'Live Fleet & Overview', icon: MapPin },
            { id: 'buses', label: 'School Buses', icon: Bus },
            { id: 'drivers', label: 'Driver Access', icon: Bus },
            { id: 'parents', label: 'Parent & Child Access', icon: Users },
          ].map((item) => {
            const Icon = item.icon;
            return (
              <button
                key={item.id}
                className={`nav-btn ${tab === item.id ? 'active' : ''}`}
                onClick={() => setTab(item.id)}
              >
                <Icon size={18} />
                {item.label}
              </button>
            );
          })}
        </nav>

        <div
          style={{
            marginTop: 'auto',
            padding: 14,
            borderRadius: 14,
            background: 'rgba(255,255,255,0.08)',
            fontSize: 12,
            lineHeight: 1.5,
          }}
        >
          <div style={{ fontWeight: 700, color: '#38bdf8', marginBottom: 4 }}>
            Live Firestore Connected
          </div>
          <div style={{ opacity: 0.85 }}>
            School: <code>{SCHOOL_ID}</code>
            <br />
            Admin: {adminProfile?.email || user.email}
          </div>
          <button
            type="button"
            onClick={handleLogout}
            style={{
              marginTop: 10,
              width: '100%',
              display: 'inline-flex',
              alignItems: 'center',
              justifyContent: 'center',
              gap: 6,
              padding: '8px 12px',
              borderRadius: 10,
              border: '1px solid rgba(255,255,255,0.22)',
              background: 'rgba(255,255,255,0.08)',
              color: '#fff',
              fontSize: 12,
              fontWeight: 700,
              cursor: 'pointer',
            }}
          >
            <LogOut size={14} /> Sign Out
          </button>
        </div>
      </aside>

      <main className="main">
        <div className="topbar">
          <div>
            <h1 style={{ fontSize: 26, fontWeight: 800, letterSpacing: '-0.02em' }}>
              Montfort Transport Access Console
            </h1>
            <p style={{ color: 'var(--muted)', fontSize: 14, marginTop: 4 }}>
              Live Firebase Auth & Cloud Firestore management for buses, drivers, parents, and routes.
            </p>
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
            <button className="btn btn-ghost" onClick={() => openModal('bus')}>
              <Plus size={16} /> Add Bus
            </button>
            <button className="btn btn-ghost" onClick={() => openModal('driver')}>
              <Plus size={16} /> Add Driver
            </button>
            <button className="btn btn-primary" onClick={() => openModal('parent')}>
              <Plus size={16} /> Add Parent
            </button>
          </div>
        </div>

        {dataError && (
          <div className="error-box" style={{ marginBottom: 18 }}>
            {dataError}
          </div>
        )}

        <div className="kpi-grid">
          {[
            { label: 'Authorized Drivers', value: `${activeDriversCount} / ${drivers.length}`, icon: Bus, color: '#1a4fd6' },
            { label: 'Authorized Parents', value: `${activeParentsCount} / ${parents.length}`, icon: UserCheck, color: '#16a34a' },
            { label: 'Active School Buses', value: buses.length, icon: MapPin, color: '#0284c7' },
            { label: 'Live Telemetry Feeds', value: liveBusEntries.length, icon: ShieldCheck, color: '#7c3aed' },
          ].map((k, idx) => {
            const Icon = k.icon;
            return (
              <motion.div
                key={k.label}
                className="card"
                initial={{ opacity: 0, y: 14 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: idx * 0.06 }}
              >
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span style={{ fontSize: 13, fontWeight: 600, color: 'var(--muted)' }}>
                    {k.label}
                  </span>
                  <div
                    style={{
                      width: 36,
                      height: 36,
                      borderRadius: 12,
                      background: `${k.color}18`,
                      color: k.color,
                      display: 'grid',
                      placeItems: 'center',
                    }}
                  >
                    <Icon size={18} />
                  </div>
                </div>
                <div style={{ fontSize: 26, fontWeight: 800, marginTop: 10 }}>
                  {loadingData ? '—' : k.value}
                </div>
              </motion.div>
            );
          })}
        </div>

        <AnimatePresence mode="wait">
          {tab === 'overview' && (
            <motion.div
              key="overview"
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -10 }}
              className="card"
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
                <div>
                  <h2 style={{ fontSize: 18, fontWeight: 800 }}>Live Nagpur Fleet Map</h2>
                  <p style={{ fontSize: 13, color: 'var(--muted)' }}>
                    Real-time positions & 1-hour route trails from Firestore <code>live_locations/</code>
                  </p>
                </div>
                <span className="pill pill-green">● Firestore Live</span>
              </div>

              <div className="map-stage">
                <svg viewBox="0 0 900 360" style={{ width: '100%', height: '100%' }}>
                  <rect width="900" height="360" fill="#f6f1e7" />
                  <ellipse cx="220" cy="120" rx="140" ry="70" fill="#cdeab0" opacity="0.65" />
                  <ellipse cx="710" cy="240" rx="160" ry="85" fill="#cdeab0" opacity="0.6" />
                  <path d="M0,260 Q280,210 520,255 T900,220" stroke="#a8d8f5" strokeWidth="26" fill="none" />
                  <path d="M80,310 Q300,190 460,160 T820,90" stroke="#fcd9a0" strokeWidth="14" fill="none" strokeLinecap="round" />
                  <path d="M120,60 Q360,140 500,210 T790,300" stroke="#fff7dc" strokeWidth="10" fill="none" strokeLinecap="round" />

                  {/* Real 1-hour route polylines from Firestore */}
                  {liveBusEntries.map((loc) => {
                    const pts = Array.isArray(loc.routePoints) ? loc.routePoints : [];
                    if (pts.length < 2) return null;
                    const pathData = pts
                      .map((p, idx) => {
                        const pos = projectToSvg(p.latitude, p.longitude);
                        return `${idx === 0 ? 'M' : 'L'}${pos.x.toFixed(1)},${pos.y.toFixed(1)}`;
                      })
                      .join(' ');
                    return (
                      <path
                        key={`route-${loc.id}`}
                        d={pathData}
                        stroke="#1a4fd6"
                        strokeWidth="4"
                        strokeOpacity="0.72"
                        strokeLinecap="round"
                        strokeLinejoin="round"
                        fill="none"
                      />
                    );
                  })}

                  {/* Montfort School Marker */}
                  <g transform={`translate(${schoolPoint.x}, ${schoolPoint.y})`}>
                    <circle r="14" fill="#f59e0b" stroke="#fff" strokeWidth="3" />
                    <text x="20" y="4" fontSize="12" fontWeight="800" fill="#0f2d82">
                      Montfort School Nagpur
                    </text>
                  </g>

                  {/* Live Bus Markers */}
                  {liveBusEntries.map((loc) => {
                    const pos = projectToSvg(loc.latitude, loc.longitude);
                    const isActive = loc.tripStatus === 'active';
                    return (
                      <g key={`pin-${loc.id}`} transform={`translate(${pos.x}, ${pos.y})`}>
                        <circle r="20" fill={isActive ? '#1a4fd6' : '#64748b'} opacity="0.2" />
                        <circle r="11" fill={isActive ? '#1a4fd6' : '#64748b'} stroke="#fff" strokeWidth="3" />
                        <text x="16" y="-10" fontSize="12" fontWeight="700" fill="#0f172a">
                          {busLabel(loc.id)} • {Math.round(loc.speed || 0)} km/h
                        </text>
                      </g>
                    );
                  })}
                </svg>
              </div>

              {liveBusEntries.length > 0 && (
                <div className="table-wrap" style={{ marginTop: 18 }}>
                  <table>
                    <thead>
                      <tr>
                        <th>Bus</th>
                        <th>Coordinates</th>
                        <th>Speed</th>
                        <th>1h Route Points</th>
                        <th>Status</th>
                        <th>Updated</th>
                      </tr>
                    </thead>
                    <tbody>
                      {liveBusEntries.map((loc) => (
                        <tr key={loc.id}>
                          <td style={{ fontWeight: 700 }}>{busLabel(loc.id)}</td>
                          <td>
                            {Number(loc.latitude).toFixed(4)}, {Number(loc.longitude).toFixed(4)}
                          </td>
                          <td>{Math.round(loc.speed || 0)} km/h</td>
                          <td>{Array.isArray(loc.routePoints) ? loc.routePoints.length : 0} pts</td>
                          <td>
                            <span className={`pill ${loc.tripStatus === 'active' ? 'pill-green' : 'pill-red'}`}>
                              {loc.tripStatus || 'idle'}
                            </span>
                          </td>
                          <td>{formatTime(loc.updatedAt)}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </motion.div>
          )}

          {(tab === 'buses' || tab === 'drivers' || tab === 'parents') && (
            <motion.div
              key={tab}
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -10 }}
              className="card"
            >
              <div
                style={{
                  display: 'flex',
                  flexWrap: 'wrap',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                  gap: 12,
                  marginBottom: 18,
                }}
              >
                <h2 style={{ fontSize: 18, fontWeight: 800 }}>
                  {tab === 'buses'
                    ? 'School Bus Fleet'
                    : tab === 'drivers'
                    ? 'Driver Access & Bus Assignments'
                    : 'Parent & Child Access Control'}
                </h2>
                <div style={{ position: 'relative', width: 280 }}>
                  <Search
                    size={16}
                    style={{ position: 'absolute', left: 12, top: 12, color: 'var(--muted)' }}
                  />
                  <input
                    className="input"
                    style={{ paddingLeft: 36 }}
                    placeholder="Search name or email..."
                    value={search}
                    onChange={(e) => setSearch(e.target.value)}
                  />
                </div>
              </div>

              <div className="table-wrap">
                {tab === 'buses' ? (
                  <table>
                    <thead>
                      <tr>
                        <th>Bus</th>
                        <th>Route</th>
                        <th>Assigned Driver</th>
                        <th>Status</th>
                        <th>Action</th>
                      </tr>
                    </thead>
                    <tbody>
                      {buses.map((bus) => {
                        const drv = drivers.find((d) => d.id === bus.driverId);
                        return (
                          <tr key={bus.id}>
                            <td>
                              <div style={{ fontWeight: 700 }}>{bus.busNumber}</div>
                              <div style={{ fontSize: 12, color: 'var(--muted)' }}>ID: {bus.id}</div>
                            </td>
                            <td>{bus.routeName || '—'}</td>
                            <td>{drv ? drv.name : bus.driverId || 'Unassigned'}</td>
                            <td>
                              <span className={`pill ${bus.isActive ? 'pill-green' : 'pill-red'}`}>
                                {bus.isActive ? 'Active' : 'Inactive'}
                              </span>
                            </td>
                            <td>
                              <button className="btn btn-danger" onClick={() => deleteBus(bus)}>
                                <Trash2 size={14} /> Delete
                              </button>
                            </td>
                          </tr>
                        );
                      })}
                    </tbody>
                  </table>
                ) : tab === 'drivers' ? (
                  <table>
                    <thead>
                      <tr>
                        <th>Driver</th>
                        <th>Assigned Bus</th>
                        <th>Access Status</th>
                        <th>Action</th>
                      </tr>
                    </thead>
                    <tbody>
                      {filteredDrivers.map((d) => {
                        const hasAccess = d.hasAccess !== false;
                        return (
                          <tr key={d.id}>
                            <td>
                              <div style={{ fontWeight: 700 }}>{d.name}</div>
                              <div style={{ fontSize: 12, color: 'var(--muted)' }}>
                                {d.email} {d.phone ? `• ${d.phone}` : ''}
                              </div>
                            </td>
                            <td>
                              <select
                                className="input"
                                style={{ maxWidth: 240 }}
                                value={d.assignedBusId || ''}
                                onChange={(e) => reassignDriverBus(d, e.target.value)}
                              >
                                <option value="">Unassigned</option>
                                {buses.map((b) => (
                                  <option key={b.id} value={b.id}>
                                    {b.busNumber}
                                  </option>
                                ))}
                              </select>
                            </td>
                            <td>
                              <span className={`pill ${hasAccess ? 'pill-green' : 'pill-red'}`}>
                                {hasAccess ? 'Access Granted' : 'Revoked'}
                              </span>
                            </td>
                            <td>
                              <button
                                className={`btn ${hasAccess ? 'btn-danger' : 'btn-success'}`}
                                onClick={() => toggleDriverAccess(d)}
                              >
                                {hasAccess ? <ShieldOff size={15} /> : <ShieldCheck size={15} />}
                                {hasAccess ? 'Revoke' : 'Grant Access'}
                              </button>
                            </td>
                          </tr>
                        );
                      })}
                    </tbody>
                  </table>
                ) : (
                  <table>
                    <thead>
                      <tr>
                        <th>Parent</th>
                        <th>Child & Grade</th>
                        <th>Authorized Bus</th>
                        <th>Access Status</th>
                        <th>Action</th>
                      </tr>
                    </thead>
                    <tbody>
                      {filteredParents.map((p) => {
                        const hasAccess = p.hasAccess !== false;
                        const linked = childrenByParent[p.id] || [];
                        const firstBus = (p.authorizedBusIds || [])[0] || '';
                        return (
                          <tr key={p.id}>
                            <td>
                              <div style={{ fontWeight: 700 }}>{p.name}</div>
                              <div style={{ fontSize: 12, color: 'var(--muted)' }}>{p.email}</div>
                            </td>
                            <td>
                              {linked.length > 0 ? (
                                linked.map((c) => (
                                  <div key={c.id}>
                                    <div style={{ fontWeight: 700 }}>{c.name}</div>
                                    <div style={{ fontSize: 12, color: 'var(--muted)' }}>{c.grade}</div>
                                  </div>
                                ))
                              ) : (
                                <span style={{ color: 'var(--muted)' }}>No child linked</span>
                              )}
                            </td>
                            <td>
                              <select
                                className="input"
                                style={{ maxWidth: 230 }}
                                value={firstBus}
                                onChange={(e) => reassignParentBus(p, e.target.value)}
                              >
                                <option value="">None</option>
                                {buses.map((b) => (
                                  <option key={b.id} value={b.id}>
                                    {b.busNumber}
                                  </option>
                                ))}
                              </select>
                            </td>
                            <td>
                              <span className={`pill ${hasAccess ? 'pill-green' : 'pill-red'}`}>
                                {hasAccess ? 'Access Granted' : 'Revoked'}
                              </span>
                            </td>
                            <td>
                              <button
                                className={`btn ${hasAccess ? 'btn-danger' : 'btn-success'}`}
                                onClick={() => toggleParentAccess(p)}
                              >
                                {hasAccess ? <ShieldOff size={15} /> : <ShieldCheck size={15} />}
                                {hasAccess ? 'Revoke' : 'Grant Access'}
                              </button>
                            </td>
                          </tr>
                        );
                      })}
                    </tbody>
                  </table>
                )}
              </div>
            </motion.div>
          )}
        </AnimatePresence>
      </main>

      <AnimatePresence>
        {modalType && (
          <motion.div
            className="modal-backdrop"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            onClick={() => !saving && setModalType(null)}
          >
            <motion.form
              className="modal"
              initial={{ scale: 0.92, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              exit={{ scale: 0.92, opacity: 0 }}
              onClick={(e) => e.stopPropagation()}
              onSubmit={handleAddSubmit}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
                <h3 style={{ fontSize: 18, fontWeight: 800 }}>
                  {modalType === 'bus'
                    ? 'Add School Bus to Firestore'
                    : modalType === 'driver'
                    ? 'Add Driver (Auth + Firestore)'
                    : 'Add Parent & Child (Auth + Firestore)'}
                </h3>
                <button
                  type="button"
                  onClick={() => !saving && setModalType(null)}
                  style={{ border: 'none', background: 'transparent', cursor: 'pointer' }}
                >
                  <X size={20} />
                </button>
              </div>

              <div style={{ display: 'grid', gap: 12 }}>
                {modalType === 'bus' ? (
                  <>
                    <input
                      className="input"
                      required
                      placeholder="Bus Number (e.g. MH-31-CB-1212)"
                      value={form.busNumber}
                      onChange={(e) => setForm({ ...form, busNumber: e.target.value })}
                    />
                    <input
                      className="input"
                      required
                      placeholder="Route (e.g. Wardha Road - Montfort)"
                      value={form.routeName}
                      onChange={(e) => setForm({ ...form, routeName: e.target.value })}
                    />
                  </>
                ) : (
                  <>
                    <input
                      className="input"
                      required
                      placeholder={modalType === 'driver' ? 'Driver Full Name' : 'Parent Full Name'}
                      value={form.name}
                      onChange={(e) => setForm({ ...form, name: e.target.value })}
                    />
                    <input
                      className="input"
                      type="email"
                      required
                      placeholder="Email Address"
                      value={form.email}
                      onChange={(e) => setForm({ ...form, email: e.target.value })}
                    />
                    <input
                      className="input"
                      type="password"
                      placeholder="Temporary Password (min 6 chars, for new login)"
                      value={form.password}
                      onChange={(e) => setForm({ ...form, password: e.target.value })}
                    />
                    <input
                      className="input"
                      placeholder="Or Existing Firebase Auth UID (optional)"
                      value={form.existingUid}
                      onChange={(e) => setForm({ ...form, existingUid: e.target.value })}
                    />
                    <input
                      className="input"
                      placeholder="Phone Number (+91 ...)"
                      value={form.phone}
                      onChange={(e) => setForm({ ...form, phone: e.target.value })}
                    />
                  </>
                )}
                {modalType === 'parent' && (
                  <>
                    <input
                      className="input"
                      required
                      placeholder="Child Full Name"
                      value={form.childName}
                      onChange={(e) => setForm({ ...form, childName: e.target.value })}
                    />
                    <input
                      className="input"
                      placeholder="Class & Section (e.g. Class 5 - B)"
                      value={form.grade}
                      onChange={(e) => setForm({ ...form, grade: e.target.value })}
                    />
                  </>
                )}
                {modalType !== 'bus' && (
                  <select
                    className="input"
                    value={form.busId}
                    onChange={(e) => setForm({ ...form, busId: e.target.value })}
                  >
                    <option value="">Assign later…</option>
                    {buses.map((b) => (
                      <option key={b.id} value={b.id}>
                        {b.busNumber}
                      </option>
                    ))}
                  </select>
                )}
              </div>

              {formError && (
                <div className="error-box" style={{ marginTop: 12 }}>
                  {formError}
                </div>
              )}

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10, marginTop: 20 }}>
                <button type="button" className="btn btn-ghost" disabled={saving} onClick={() => setModalType(null)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary" disabled={saving}>
                  {saving ? <Loader2 size={16} className="spin" /> : <CheckCircle2 size={16} />}
                  {saving
                    ? 'Saving…'
                    : modalType === 'bus'
                    ? 'Save Bus'
                    : 'Create Login & Save'}
                </button>
              </div>
            </motion.form>
          </motion.div>
        )}
      </AnimatePresence>

      <AnimatePresence>
        {toast && (
          <motion.div
            initial={{ opacity: 0, y: 24 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: 24 }}
            style={{
              position: 'fixed',
              bottom: 24,
              right: 24,
              background: toast.type === 'error' ? '#b91c1c' : '#0f172a',
              color: '#fff',
              padding: '12px 18px',
              borderRadius: 14,
              fontSize: 13,
              fontWeight: 600,
              boxShadow: '0 12px 30px rgba(15, 23, 42, 0.25)',
              zIndex: 60,
            }}
          >
            {toast.msg}
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
