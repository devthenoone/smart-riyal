import { NavLink } from 'react-router-dom'
import { LayoutDashboard, Receipt, PiggyBank, Bot, BarChart3, LogOut } from 'lucide-react'

const links = [
  { to: '/', label: 'Dashboard', icon: LayoutDashboard },
  { to: '/expenses', label: 'Expenses', icon: Receipt },
  { to: '/budget', label: 'Budget', icon: PiggyBank },
  { to: '/ai', label: 'AI Advisor', icon: Bot },
  { to: '/reports', label: 'Reports', icon: BarChart3 },
]

export default function Navbar({ onLogout }) {
  return (
    <header className="bg-white border-b border-gray-200 sticky top-0 z-50">
      <div className="max-w-6xl mx-auto px-4">
        <div className="flex items-center justify-between h-16">
          <div className="flex items-center gap-2">
            <span className="text-2xl">🇶🇦</span>
            <div>
              <div className="font-bold text-qatar-maroon leading-tight">Qatar Budget AI</div>
              <div className="text-[10px] text-gray-400 leading-tight">Smart Riyal</div>
            </div>
          </div>

          <nav className="hidden md:flex items-center gap-1">
            {links.map(({ to, label, icon: Icon }) => (
              <NavLink key={to} to={to} end={to === '/'}
                className={({ isActive }) =>
                  `flex items-center gap-1.5 px-3 py-2 rounded-lg text-sm font-medium transition-colors ${
                    isActive
                      ? 'bg-qatar-maroon text-white'
                      : 'text-gray-600 hover:bg-gray-100'
                  }`
                }>
                <Icon size={15} />
                {label}
              </NavLink>
            ))}
          </nav>

          <button onClick={onLogout}
            className="flex items-center gap-1.5 text-sm text-gray-500 hover:text-qatar-maroon transition-colors px-3 py-2 rounded-lg hover:bg-gray-100">
            <LogOut size={15} />
            <span className="hidden sm:block">Logout</span>
          </button>
        </div>

        {/* Mobile nav */}
        <div className="flex md:hidden overflow-x-auto gap-1 pb-2">
          {links.map(({ to, label, icon: Icon }) => (
            <NavLink key={to} to={to} end={to === '/'}
              className={({ isActive }) =>
                `flex items-center gap-1 px-3 py-1.5 rounded-lg text-xs font-medium whitespace-nowrap transition-colors ${
                  isActive ? 'bg-qatar-maroon text-white' : 'text-gray-600 hover:bg-gray-100'
                }`
              }>
              <Icon size={13} />
              {label}
            </NavLink>
          ))}
        </div>
      </div>
    </header>
  )
}
