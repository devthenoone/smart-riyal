import { useEffect, useState } from 'react'
import { getExpenses, getReport, getUser } from '../api'
import { format, subMonths } from 'date-fns'
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer,
  LineChart, Line, Legend, AreaChart, Area
} from 'recharts'

const MONTHS = Array.from({ length: 6 }, (_, i) => {
  const d = subMonths(new Date(), 5 - i)
  return { month: d.getMonth() + 1, year: d.getFullYear(), label: format(d, 'MMM yy') }
})

const COLORS = {
  food: '#8D1B3D', transport: '#2563eb', gym: '#16a34a',
  clothing: '#9333ea', entertainment: '#ea580c', savings: '#0891b2', other: '#64748b'
}

export default function Reports({ userId }) {
  const [user, setUser] = useState(null)
  const [report, setReport] = useState(null)
  const [monthlyData, setMonthlyData] = useState([])
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    const load = async () => {
      const [u, r] = await Promise.all([getUser(userId), getReport(userId)])
      setUser(u)
      setReport(r)

      const rows = await Promise.all(
        MONTHS.map(async ({ month, year, label }) => {
          const exps = await getExpenses(userId, { month, year })
          const total = exps.reduce((s, e) => s + e.amount, 0)
          const byKey = {}
          exps.forEach(e => {
            const key = { 'Food & Groceries': 'food', 'Restaurants & Delivery': 'food', Transport: 'transport', 'Gym & Sports': 'gym', 'Clothing & Shopping': 'clothing', Entertainment: 'entertainment', Savings: 'savings' }[e.category] || 'other'
            byKey[key] = (byKey[key] || 0) + e.amount
          })
          return { label, total: Math.round(total), ...Object.fromEntries(Object.entries(byKey).map(([k, v]) => [k, Math.round(v)])) }
        })
      )
      setMonthlyData(rows)
    }
    load().finally(() => setLoading(false))
  }, [userId])

  if (loading) return (
    <div className="flex items-center justify-center h-64">
      <div className="w-8 h-8 border-4 border-qatar-maroon border-t-transparent rounded-full animate-spin" />
    </div>
  )

  if (!user || !report) return null
  const { monthly_summary: s } = report

  const savingsData = MONTHS.map((m, i) => ({
    label: m.label,
    income: Math.round(s.remaining_income),
    spent: monthlyData[i]?.total || 0,
    saved: Math.max(0, Math.round(s.remaining_income) - (monthlyData[i]?.total || 0))
  }))

  const catData = Object.entries(s.by_category || {})
    .filter(([, v]) => v > 0)
    .map(([name, value]) => ({ name: name.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase()), value: Math.round(value), fill: COLORS[name] || '#64748b' }))
    .sort((a, b) => b.value - a.value)

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-xl font-bold text-gray-800">Financial Reports</h2>
        <p className="text-sm text-gray-500">6-month spending analysis</p>
      </div>

      {/* Summary Cards */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
        {[
          { label: 'Monthly Salary', value: `${s.salary.toLocaleString()} QAR`, color: 'text-gray-800' },
          { label: 'Fixed Costs', value: `${s.fixed_expenses.toLocaleString()} QAR`, color: 'text-red-600' },
          { label: 'Variable Spend', value: `${s.total_spent.toLocaleString()} QAR`, color: 'text-orange-600' },
          { label: 'Net Savings', value: `${s.total_savings.toLocaleString()} QAR`, color: s.total_savings >= 0 ? 'text-green-600' : 'text-red-600' },
        ].map(c => (
          <div key={c.label} className="card text-center">
            <div className={`text-xl font-bold ${c.color}`}>{c.value}</div>
            <div className="text-xs text-gray-500 mt-0.5">{c.label}</div>
          </div>
        ))}
      </div>

      {/* Monthly Total Trend */}
      <div className="card">
        <h3 className="font-bold text-gray-800 mb-4">Monthly Spending Trend</h3>
        <ResponsiveContainer width="100%" height={220}>
          <AreaChart data={monthlyData}>
            <defs>
              <linearGradient id="spendGrad" x1="0" y1="0" x2="0" y2="1">
                <stop offset="5%" stopColor="#8D1B3D" stopOpacity={0.3} />
                <stop offset="95%" stopColor="#8D1B3D" stopOpacity={0} />
              </linearGradient>
            </defs>
            <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
            <XAxis dataKey="label" tick={{ fontSize: 12 }} />
            <YAxis tick={{ fontSize: 11 }} />
            <Tooltip formatter={(v) => `${v.toLocaleString()} QAR`} />
            <Area type="monotone" dataKey="total" stroke="#8D1B3D" strokeWidth={2} fill="url(#spendGrad)" name="Total Spent" />
          </AreaChart>
        </ResponsiveContainer>
      </div>

      {/* Savings vs Spending */}
      <div className="card">
        <h3 className="font-bold text-gray-800 mb-4">Income vs Spending vs Savings</h3>
        <ResponsiveContainer width="100%" height={220}>
          <BarChart data={savingsData}>
            <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
            <XAxis dataKey="label" tick={{ fontSize: 12 }} />
            <YAxis tick={{ fontSize: 11 }} />
            <Tooltip formatter={(v) => `${v.toLocaleString()} QAR`} />
            <Legend />
            <Bar dataKey="spent" fill="#8D1B3D" name="Spent" radius={[4, 4, 0, 0]} />
            <Bar dataKey="saved" fill="#C9A227" name="Saved" radius={[4, 4, 0, 0]} />
          </BarChart>
        </ResponsiveContainer>
      </div>

      {/* Category Breakdown */}
      <div className="card">
        <h3 className="font-bold text-gray-800 mb-4">This Month — Category Breakdown</h3>
        {catData.length === 0 ? (
          <div className="text-center py-8 text-gray-400">No expenses recorded this month</div>
        ) : (
          <div className="space-y-3">
            {catData.map((c) => {
              const pct = Math.round((c.value / s.total_spent) * 100)
              const budget = s.budget_plan?.[c.name.toLowerCase().replace(/ /g, '_')] || 0
              return (
                <div key={c.name}>
                  <div className="flex justify-between text-sm mb-1">
                    <span className="text-gray-700 font-medium">{c.name}</span>
                    <div className="flex items-center gap-2">
                      <span className="text-gray-400 text-xs">{pct}%</span>
                      <span className="font-bold text-gray-800">{c.value.toLocaleString()} QAR</span>
                      {budget > 0 && (
                        <span className={`text-xs px-1.5 py-0.5 rounded-full ${c.value > budget ? 'bg-red-100 text-red-600' : 'bg-green-100 text-green-600'}`}>
                          {c.value > budget ? '▲ over' : '✓ ok'}
                        </span>
                      )}
                    </div>
                  </div>
                  <div className="h-2.5 bg-gray-100 rounded-full overflow-hidden">
                    <div className="h-full rounded-full" style={{ width: `${pct}%`, background: c.fill }} />
                  </div>
                </div>
              )
            })}
          </div>
        )}
      </div>

      {/* Monthly Category Bars */}
      {monthlyData.some(m => m.food || m.transport || m.gym) && (
        <div className="card">
          <h3 className="font-bold text-gray-800 mb-4">Category Spend by Month</h3>
          <ResponsiveContainer width="100%" height={220}>
            <BarChart data={monthlyData}>
              <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
              <XAxis dataKey="label" tick={{ fontSize: 12 }} />
              <YAxis tick={{ fontSize: 11 }} />
              <Tooltip formatter={(v) => `${v.toLocaleString()} QAR`} />
              <Legend />
              {['food', 'transport', 'gym', 'clothing', 'entertainment'].map(cat => (
                <Bar key={cat} dataKey={cat} stackId="a" fill={COLORS[cat]} name={cat.charAt(0).toUpperCase() + cat.slice(1)} />
              ))}
            </BarChart>
          </ResponsiveContainer>
        </div>
      )}
    </div>
  )
}
