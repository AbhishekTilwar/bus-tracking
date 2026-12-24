import React, { useEffect, useState } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import {
  Bus,
  CheckCircle2,
  MapPin,
  Plus,
  Search,
  ShieldCheck,
  ShieldOff,
  Users,
  UserCheck,
  X,
} from 'lucide-react';

const INITIAL_BUSES = [
  { id: 'bus_04', busNumber: 'MH-31-CB-0404 (Bus 04)', route: 'Civil Lines - Dharampeth - Montfort' },
  { id: 'bus_07', busNumber: 'MH-31-CB-0707 (Bus 07)', route: 'Wardha Road - Pratap Nagar - Montfort' },
  { id: 'bus_11', busNumber: 'MH-31-CB-1111 (Bus 11)', route: 'Sitabuldi - Ramdaspeth - Montfort' },
];

const INITIAL_DRIVERS = [
  {
    id: 'driver_rajesh',
    name: 'Rajesh Deshmukh',
    email: 'driver@montfortnagpur.edu.in',
    phone: '+91 98230 11223',
    busId: 'bus_04',
    hasAccess: true,
    tripStatus: 'Active',
  },
  {
    id: 'driver_suresh',
    name: 'Suresh Kulkarni',
    email: 'suresh.driver@montfortnagpur.edu.in',
    phone: '+91 98230 77889',
    busId: 'bus_07',
    hasAccess: true,
    tripStatus: 'Idle',
  },
];

const INITIAL_PARENTS = [
  {
    id: 'parent_ananya',
    name: 'Priya Sharma',
    email: 'parent@montfortnagpur.edu.in',
    childName: 'Aarav Sharma',
    grade: 'Class 5 - B',
    busId: 'bus_04',
    hasAccess: true,
  },
  {
    id: 'parent_rohit',
    name: 'Rohit Joshi',
    email: 'rohit.joshi@montfortnagpur.edu.in',
    childName: 'Ananya Joshi',
    grade: 'Class 7 - A',
    busId: 'bus_07',
    hasAccess: true,
  },
  {
    id: 'parent_meera',
    name: 'Meera Patil',
    email: 'meera.patil@montfortnagpur.edu.in',
    childName: 'Kabir Patil',
    grade: 'Class 3 - C',
    busId: 'bus_11',
    hasAccess: false,
  },
];

export default function App() {
  const [tab, setTab] = useState('overview');
  const [buses, setBuses] = useState(INITIAL_BUSES);
  const [drivers, setDrivers] = useState(INITIAL_DRIVERS);
  const [parents, setParents] = useState(INITIAL_PARENTS);
  const [search, setSearch] = useState('');
  const [modalType, setModalType] = useState(null); // 'bus' | 'driver' | 'parent' | null
  const [toast, setToast] = useState(null);
  const [busTick, setBusTick] = useState(0);

  const [form, setForm] = useState({
    name: '',
    email: '',
    phone: '',
    childName: '',
    grade: '',
    busId: 'bus_04',
    busNumber: '',
    route: '',
  });

  useEffect(() => {
    const id = setInterval(() => setBusTick((t) => (t + 1) % 100), 1200);
    return () => clearInterval(id);
  }, []);

  const showToast = (msg) => {
    setToast(msg);
    setTimeout(() => setToast(null), 3000);
  };

  const busLabel = (busId) =>
    buses.find((b) => b.id === busId)?.busNumber ?? busId;

  const toggleDriverAccess = (id) => {
    setDrivers((prev) =>
      prev.map((d) => {
        if (d.id !== id) return d;
        const next = !d.hasAccess;
        showToast(
          next
            ? `Granted Driver App access to ${d.name}`
            : `Revoked Driver App access for ${d.name}`
        );
        return { ...d, hasAccess: next };
      })
    );
  };

  const toggleParentAccess = (id) => {
    setParents((prev) =>
      prev.map((p) => {
        if (p.id !== id) return p;
        const next = !p.hasAccess;
        showToast(
          next
            ? `Granted Parent App access to ${p.name}`
            : `Revoked Parent App access for ${p.name}`
        );
        return { ...p, hasAccess: next };
      })
    );
  };

  const reassignDriverBus = (id, busId) => {
    setDrivers((prev) => prev.map((d) => (d.id === id ? { ...d, busId } : d)));
    showToast(`Updated bus assignment to ${busLabel(busId)}`);
  };

  const handleAddSubmit = (e) => {
    e.preventDefault();

    if (modalType === 'bus') {
      const busNumber = form.busNumber.trim();
      const route = form.route.trim();
      if (!busNumber || !route) return;

      setBuses((prev) => [
        {
          id: `bus_${Date.now()}`,
          busNumber,
          route,
        },
        ...prev,
      ]);
      showToast(`Bus ${busNumber} added`);
    } else if (modalType === 'driver') {
      if (!form.name.trim() || !form.email.trim()) return;
      setDrivers((prev) => [
        {
          id: `driver_${Date.now()}`,
          name: form.name.trim(),
          email: form.email.trim(),
          phone: form.phone.trim() || '+91 98230 00000',
          busId: form.busId,
          hasAccess: true,
          tripStatus: 'Idle',
        },
        ...prev,
      ]);
      showToast(`Driver ${form.name} added & granted access`);
    } else if (modalType === 'parent') {
      if (!form.name.trim() || !form.email.trim()) return;
      setParents((prev) => [
        {
          id: `parent_${Date.now()}`,
          name: form.name.trim(),
          email: form.email.trim(),
          childName: form.childName.trim() || 'Student',
          grade: form.grade.trim() || 'Class 5',
          busId: form.busId,
          hasAccess: true,
        },
        ...prev,
      ]);
      showToast(`Parent ${form.name} added & granted access`);
    }

    setForm({
      name: '',
      email: '',
      phone: '',
      childName: '',
      grade: '',
      busId: buses[0]?.id ?? 'bus_04',
      busNumber: '',
      route: '',
    });
    setModalType(null);
  };

  const filteredDrivers = drivers.filter(
    (d) =>
      d.name.toLowerCase().includes(search.toLowerCase()) ||
      d.email.toLowerCase().includes(search.toLowerCase())
  );

  const filteredParents = parents.filter(
    (p) =>
      p.name.toLowerCase().includes(search.toLowerCase()) ||
      p.childName.toLowerCase().includes(search.toLowerCase()) ||
      p.email.toLowerCase().includes(search.toLowerCase())
  );

  const activeDriversCount = drivers.filter((d) => d.hasAccess).length;
  const activeParentsCount = parents.filter((p) => p.hasAccess).length;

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
            Firestore Role Sync
          </div>
          <div style={{ opacity: 0.8 }}>
            School ID: <code>montfort_nagpur</code>
            <br />
            Changes map directly to <code>drivers/</code> and <code>parents/</code>.
          </div>
        </div>
      </aside>

      <main className="main">
        <div className="topbar">
          <div>
            <h1 style={{ fontSize: 26, fontWeight: 800, letterSpacing: '-0.02em' }}>
              Montfort Transport Access Console
            </h1>
            <p style={{ color: 'var(--muted)', fontSize: 14, marginTop: 4 }}>
              Grant or revoke Driver & Parent app access and monitor live buses in Nagpur.
            </p>
          </div>
          <div style={{ display: 'flex', gap: 10 }}>
            <button className="btn btn-ghost" onClick={() => setModalType('bus')}>
              <Plus size={16} /> Add Bus
            </button>
            <button className="btn btn-ghost" onClick={() => setModalType('driver')}>
              <Plus size={16} /> Grant Driver Access
            </button>
            <button className="btn btn-primary" onClick={() => setModalType('parent')}>
              <Plus size={16} /> Grant Parent Access
            </button>
          </div>
        </div>

        <div className="kpi-grid">
          {[
            { label: 'Authorized Drivers', value: `${activeDriversCount} / ${drivers.length}`, icon: Bus, color: '#1a4fd6' },
            { label: 'Authorized Parents', value: `${activeParentsCount} / ${parents.length}`, icon: UserCheck, color: '#16a34a' },
            { label: 'Active School Buses', value: buses.length, icon: MapPin, color: '#0284c7' },
            { label: 'Security Rules', value: 'Enforced', icon: ShieldCheck, color: '#7c3aed' },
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
                <div style={{ fontSize: 26, fontWeight: 800, marginTop: 10 }}>{k.value}</div>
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
                    NomadMingle warm street palette • Simulated live telemetry for Montfort School Nagpur
                  </p>
                </div>
                <span className="pill pill-green">● Live Telemetry</span>
              </div>

              <div className="map-stage">
                <svg viewBox="0 0 900 360" style={{ width: '100%', height: '100%' }}>
                  <rect width="900" height="360" fill="#f6f1e7" />
                  <ellipse cx="220" cy="120" rx="140" ry="70" fill="#cdeab0" opacity="0.7" />
                  <ellipse cx="710" cy="240" rx="160" ry="85" fill="#cdeab0" opacity="0.65" />
                  <path d="M0,260 Q280,210 520,255 T900,220" stroke="#a8d8f5" strokeWidth="26" fill="none" />
                  <path d="M80,310 Q300,190 460,160 T820,90" stroke="#fcd9a0" strokeWidth="14" fill="none" strokeLinecap="round" />
                  <path d="M120,60 Q360,140 500,210 T790,300" stroke="#fff7dc" strokeWidth="10" fill="none" strokeLinecap="round" />
                  <path
                    d="M140,280 Q320,185 480,155 T760,115"
                    stroke="#1a4fd6"
                    strokeWidth="4"
                    strokeDasharray="8 8"
                    fill="none"
                  />
                  {/* Montfort School Marker */}
                  <g transform="translate(140, 280)">
                    <circle r="18" fill="#f59e0b" stroke="#fff" strokeWidth="3" />
                    <text x="26" y="5" fontSize="13" fontWeight="800" fill="#0f2d82">
                      Montfort School Nagpur
                    </text>
                  </g>
                  {/* Animated Bus 04 */}
                  <motion.g
                    animate={{
                      x: 160 + ((busTick * 5.8) % 580),
                      y: 265 - Math.sin(((busTick * 5.8) % 580) / 180) * 110,
                    }}
                    transition={{ duration: 1.1, ease: 'easeInOut' }}
                  >
                    <circle r="22" fill="#1a4fd6" opacity="0.18" />
                    <circle r="13" fill="#1a4fd6" stroke="#fff" strokeWidth="3" />
                    <text x="18" y="4" fontSize="12" fontWeight="700" fill="#0f172a">
                      Bus 04 • 28 km/h
                    </text>
                  </motion.g>
                </svg>
              </div>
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
                        <th>Status</th>
                      </tr>
                    </thead>
                    <tbody>
                      {buses.map((bus) => (
                        <tr key={bus.id}>
                          <td>
                            <div style={{ fontWeight: 700 }}>{bus.busNumber}</div>
                            <div style={{ fontSize: 12, color: 'var(--muted)' }}>
                              ID: {bus.id}
                            </div>
                          </td>
                          <td>{bus.route}</td>
                          <td>
                            <span className="pill pill-green">Active</span>
                          </td>
                        </tr>
                      ))}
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
                      {filteredDrivers.map((d) => (
                        <tr key={d.id}>
                          <td>
                            <div style={{ fontWeight: 700 }}>{d.name}</div>
                            <div style={{ fontSize: 12, color: 'var(--muted)' }}>
                              {d.email} • {d.phone}
                            </div>
                          </td>
                          <td>
                            <select
                              className="input"
                              style={{ maxWidth: 230 }}
                              value={d.busId}
                              onChange={(e) => reassignDriverBus(d.id, e.target.value)}
                            >
                              {buses.map((b) => (
                                <option key={b.id} value={b.id}>
                                  {b.busNumber}
                                </option>
                              ))}
                            </select>
                          </td>
                          <td>
                            <span className={`pill ${d.hasAccess ? 'pill-green' : 'pill-red'}`}>
                              {d.hasAccess ? 'Access Granted' : 'Revoked'}
                            </span>
                          </td>
                          <td>
                            <button
                              className={`btn ${d.hasAccess ? 'btn-danger' : 'btn-success'}`}
                              onClick={() => toggleDriverAccess(d.id)}
                            >
                              {d.hasAccess ? <ShieldOff size={15} /> : <ShieldCheck size={15} />}
                              {d.hasAccess ? 'Revoke' : 'Grant Access'}
                            </button>
                          </td>
                        </tr>
                      ))}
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
                      {filteredParents.map((p) => (
                        <tr key={p.id}>
                          <td>
                            <div style={{ fontWeight: 700 }}>{p.name}</div>
                            <div style={{ fontSize: 12, color: 'var(--muted)' }}>{p.email}</div>
                          </td>
                          <td>
                            <div style={{ fontWeight: 700 }}>{p.childName}</div>
                            <div style={{ fontSize: 12, color: 'var(--muted)' }}>{p.grade}</div>
                          </td>
                          <td>
                            <span className="pill pill-blue">{busLabel(p.busId)}</span>
                          </td>
                          <td>
                            <span className={`pill ${p.hasAccess ? 'pill-green' : 'pill-red'}`}>
                              {p.hasAccess ? 'Access Granted' : 'Revoked'}
                            </span>
                          </td>
                          <td>
                            <button
                              className={`btn ${p.hasAccess ? 'btn-danger' : 'btn-success'}`}
                              onClick={() => toggleParentAccess(p.id)}
                            >
                              {p.hasAccess ? <ShieldOff size={15} /> : <ShieldCheck size={15} />}
                              {p.hasAccess ? 'Revoke' : 'Grant Access'}
                            </button>
                          </td>
                        </tr>
                      ))}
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
            onClick={() => setModalType(null)}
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
                    ? 'Add School Bus'
                    : modalType === 'driver'
                    ? 'Grant Driver App Access'
                    : 'Grant Parent App Access'}
                </h3>
                <button
                  type="button"
                  onClick={() => setModalType(null)}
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
                      value={form.route}
                      onChange={(e) => setForm({ ...form, route: e.target.value })}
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
                  </>
                )}
                {modalType === 'driver' ? (
                  <input
                    className="input"
                    placeholder="Phone Number (+91 ...)"
                    value={form.phone}
                    onChange={(e) => setForm({ ...form, phone: e.target.value })}
                  />
                ) : modalType === 'parent' ? (
                  <>
                    <input
                      className="input"
                      required
                      placeholder="Child Name"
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
                ) : null}
                {modalType !== 'bus' && (
                  <select
                    className="input"
                    value={form.busId}
                    onChange={(e) => setForm({ ...form, busId: e.target.value })}
                  >
                    {buses.map((b) => (
                      <option key={b.id} value={b.id}>
                        {b.busNumber}
                      </option>
                    ))}
                  </select>
                )}
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10, marginTop: 20 }}>
                <button type="button" className="btn btn-ghost" onClick={() => setModalType(null)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary">
                  <CheckCircle2 size={16} />
                  {modalType === 'bus' ? 'Save Bus' : 'Save & Grant Access'}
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
              background: '#0f172a',
              color: '#fff',
              padding: '12px 18px',
              borderRadius: 14,
              fontSize: 13,
              fontWeight: 600,
              boxShadow: '0 12px 30px rgba(15, 23, 42, 0.25)',
              zIndex: 60,
            }}
          >
            {toast}
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
