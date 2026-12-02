import { useEffect, useState } from 'react'
import { getUser, getReport } from '../api'
import { TrendingUp, TrendingDown, Wallet, Target, AlertTriangle, Lightbulb } from 'lucide-react'
import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip } from 'recharts'

const COLORS = ['#8D1B3D', '#C9A227', '#2563eb', '#16a34a', '#9333ea', '#ea580c', '#0891b2', '#64748b']

const LIFESTYLE_LABELS = { cheap: '💰 Budget Saver', middle: '🏠 Middle Class', rich: '✨ Premium Life' }

function StatCard({ icon: Icon, label, value, sub, color = 'text-qatar-maroon' }) {
  return (
    <div className="card flex items-center gap-4">
      <div className={`p-3 rounded-xl bg-gray-50 ${color}`}>
        <Icon size={20} />
      </div>
      <div className="flex-1 min-w-0">
        <div className="text-xs text-gray-500 font-medium">{label}</div>
        <div className="text-xl font-bold text-gray-900 truncate">{value}</div>
        {sub && <div className="text-xs text-gray-400">{sub}</div>}
      </div>
    </div>
  )
}

export default function Dashboard({ userId }) {
  const [user, setUser] = useState(null)
  const [report, setReport] = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    Promise.all([getUser(userId), getReport(userId)])
      .then(([u, r]) => { setUser(u); setReport(r) })
      .finally(() => setLoading(false))
  }, [userId])

  if (loading) return (
    <div className="flex items-center justify-center h-64">
      <div className="w-8 h-8 border-4 border-qatar-maroon border-t-transparent rounded-full animate-spin" />
    </div>
  )

  if (!user || !report) return null

  const { monthly_summary: s, predictions, score, score_label } = report
  const pieData = Object.entries(s.by_category || {})
    .filter(([, v]) => v > 0)
    .map(([name, value]) => ({ name: name.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase()), value }))

  const scoreColor = score >= 80 ? 'text-green-600' : score >= 65 ? 'text-blue-600' : score >= 50 ? 'text-yellow-600' : 'text-red-600'
  const scoreBg = score >= 80 ? 'bg-green-50' : score >= 65 ? 'bg-blue-50' : score >= 50 ? 'bg-yellow-50' : 'bg-red-50'

  return (
    <div className="space-y-6">
      {/* Welcome */}
      <div className="bg-gradient-to-r from-qatar-maroon to-qatar-dark rounded-2xl p-6 text-white">
        <div className="flex items-start justify-between">
          <div>
            <h1 className="text-2xl font-bold">Hello, {user.name} 👋</h1>
            <p className="text-white/70 text-sm mt-1">{LIFESTYLE_LABELS[user.lifestyle_type]} · {new Date().toLocaleDateString('en-GB', { month: 'long', year: 'numeric' })}</p>
          </div>
          <div className={`text-center px-4 py-2 rounded-xl ${scoreBg}`}>
            <div className={`text-2xl font-bold ${scoreColor}`}>{score}</div>
            <div className={`text-xs font-medium ${scoreColor}`}>{score_label}</div>
          </div>
        </div>
        <div className="grid grid-cols-3 gap-4 mt-5">
          <div className="bg-white/10 rounded-xl p-3 text-center">
            <div className="text-xs text-white/60">Salary</div>
            <div className="font-bold">{s.salary.toLocaleString()} QAR</div>
          </div>
          <div className="bg-white/10 rounded-xl p-3 text-center">
            <div className="text-xs text-white/60">Available</div>
            <div className="font-bold">{s.remaining_income.toLocaleString()} QAR</div>
          </div>
          <div className="bg-white/10 rounded-xl p-3 text-center">
            <div className="text-xs text-white/60">Savings</div>
            <div className={`font-bold ${s.total_savings > 0 ? 'text-green-300' : 'text-red-300'}`}>
              {s.total_savings.toLocaleString()} QAR
            </div>
          </div>
        </div>
      </div>

      {/* Stat Cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard icon={Wallet} label="Spent This Month" value={`${s.total_spent.toLocaleString()} QAR`} sub={`of ${s.remaining_income.toLocaleString()} available`} />
        <StatCard icon={TrendingUp} label="Savings Rate" value={`${s.savings_rate}%`} sub={`${s.total_savings.toLocaleString()} QAR saved`} color="text-green-600" />
        <StatCard icon={Target} label="Projected Total" value={`${(predictions.projected_total || 0).toLocaleString()} QAR`} sub={`Day ${predictions.days_elapsed} of 30`} color="text-blue-600" />
        <StatCard icon={TrendingDown} label="Daily Spend" value={`${(predictions.daily_rate || 0).toFixed(0)} QAR`} sub="average per day" color="text-purple-600" />
      </div>

      <div className="grid lg:grid-cols-2 gap-6">
        {/* Spending Breakdown */}
        <div className="card">
          <h3 className="font-bold text-gray-800 mb-4">Spending Breakdown</h3>
          {pieData.length === 0 ? (
            <div className="text-center py-8 text-gray-400">
              <p className="text-4xl mb-2">📊</p>
              <p className="text-sm">No expenses this month yet</p>
            </div>
          ) : (
            <div className="flex items-center gap-4">
              <ResponsiveContainer width={160} height={160}>
                <PieChart>
                  <Pie data={pieData} cx="50%" cy="50%" innerRadius={45} outerRadius={75} paddingAngle={3} dataKey="value">
                    {pieData.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}
                  </Pie>
                  <Tooltip formatter={(v) => `${v.toLocaleString()} QAR`} />
                </PieChart>
              </ResponsiveContainer>
              <div className="flex-1 space-y-2">
                {pieData.map((item, i) => (
                  <div key={i} className="flex items-center justify-between text-sm">
                    <div className="flex items-center gap-2">
                      <div className="w-2.5 h-2.5 rounded-full" style={{ background: COLORS[i % COLORS.length] }} />
                      <span className="text-gray-600 text-xs">{item.name}</span>
                    </div>
                    <span className="font-semibold text-xs">{item.value.toLocaleString()}</span>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>

        {/* Budget vs Actual */}
        <div className="card">
          <h3 className="font-bold text-gray-800 mb-4">Budget vs Actual</h3>
          <div className="space-y-3">
            {Object.entries(s.budget_plan).slice(0, 6).map(([cat, planned]) => {
              const actual = s.by_category?.[cat] || 0
              const pct = Math.min((actual / Math.max(planned, 1)) * 100, 100)
              const over = actual > planned
              return (
                <div key={cat}>
                  <div className="flex justify-between text-xs mb-1">
                    <span className="text-gray-600 capitalize">{cat}</span>
                    <span className={`font-medium ${over ? 'text-red-500' : 'text-gray-700'}`}>
                      {actual.toFixed(0)} / {planned.toFixed(0)} QAR
                    </span>
                  </div>
                  <div className="h-2 bg-gray-100 rounded-full overflow-hidden">
                    <div className={`h-full rounded-full transition-all ${over ? 'bg-red-400' : 'bg-qatar-maroon'}`}
                      style={{ width: `${pct}%` }} />
                  </div>
                </div>
              )
            })}
          </div>
        </div>
      </div>

      {/* Warnings & Tips */}
      {(s.warnings?.length > 0 || s.tips?.length > 0) && (
        <div className="grid md:grid-cols-2 gap-4">
          {s.warnings?.length > 0 && (
            <div className="card border-l-4 border-l-red-400">
              <div className="flex items-center gap-2 mb-3">
                <AlertTriangle size={16} className="text-red-500" />
                <h3 className="font-bold text-gray-800">Warnings</h3>
              </div>
              <ul className="space-y-2">
                {s.warnings.map((w, i) => (
                  <li key={i} className="text-sm text-gray-700 bg-red-50 rounded-lg px-3 py-2">{w}</li>
                ))}
              </ul>
            </div>
          )}
          {s.tips?.length > 0 && (
            <div className="card border-l-4 border-l-qatar-gold">
              <div className="flex items-center gap-2 mb-3">
                <Lightbulb size={16} className="text-qatar-gold" />
                <h3 className="font-bold text-gray-800">AI Tips</h3>
              </div>
              <ul className="space-y-2">
                {s.tips.slice(0, 4).map((t, i) => (
                  <li key={i} className="text-sm text-gray-700 bg-yellow-50 rounded-lg px-3 py-2">{t}</li>
                ))}
              </ul>
            </div>
          )}
        </div>
      )}
    </div>
  )
}
