import { useEffect, useState } from 'react'
import { getUser, getReport, getLifestyleData, updateUser } from '../api'
import toast from 'react-hot-toast'
import { ShoppingCart, Dumbbell, Bus, Utensils, CheckCircle } from 'lucide-react'

const LIFESTYLE_INFO = {
  cheap: { label: 'Budget Saver', emoji: '💰', desc: 'Maximize savings, minimize spend', color: 'from-green-600 to-green-700' },
  middle: { label: 'Middle Class', emoji: '🏠', desc: 'Balanced lifestyle with smart choices', color: 'from-blue-600 to-blue-700' },
  rich: { label: 'Premium Life', emoji: '✨', desc: 'Premium experiences within budget', color: 'from-yellow-600 to-yellow-700' },
}

const CAT_ICONS = { food: '🍽️', transport: '🚇', gym: '🏋️', clothing: '👕', entertainment: '🎬', skincare: '✨', savings: '💰', emergency: '🆘', other: '📦' }

export default function BudgetPlanner({ userId }) {
  const [user, setUser] = useState(null)
  const [report, setReport] = useState(null)
  const [lifestyle, setLifestyle] = useState(null)
  const [loading, setLoading] = useState(true)
  const [switching, setSwitching] = useState(false)

  const load = async () => {
    const [u, r] = await Promise.all([getUser(userId), getReport(userId)])
    setUser(u)
    setReport(r)
    const ld = await getLifestyleData(u.lifestyle_type)
    setLifestyle(ld)
    setLoading(false)
  }

  useEffect(() => { load() }, [userId])

  const switchLifestyle = async (type) => {
    setSwitching(true)
    try {
      await updateUser(userId, { lifestyle_type: type })
      toast.success(`Switched to ${LIFESTYLE_INFO[type].label}`)
      load()
    } catch {
      toast.error('Failed to update')
    } finally {
      setSwitching(false)
    }
  }

  if (loading) return (
    <div className="flex items-center justify-center h-64">
      <div className="w-8 h-8 border-4 border-qatar-maroon border-t-transparent rounded-full animate-spin" />
    </div>
  )

  if (!user || !report) return null

  const { monthly_summary: s } = report
  const info = LIFESTYLE_INFO[user.lifestyle_type]
  const remaining = s.remaining_income

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-xl font-bold text-gray-800">Budget Planner</h2>
        <p className="text-sm text-gray-500">Your personalized monthly budget based on lifestyle</p>
      </div>

      {/* Lifestyle Switcher */}
      <div className="grid grid-cols-3 gap-3">
        {Object.entries(LIFESTYLE_INFO).map(([key, li]) => (
          <button key={key} onClick={() => user.lifestyle_type !== key && switchLifestyle(key)}
            disabled={switching}
            className={`p-4 rounded-2xl border-2 text-center transition-all ${user.lifestyle_type === key
              ? 'border-qatar-maroon bg-qatar-maroon text-white shadow-lg'
              : 'border-gray-200 bg-white hover:border-qatar-maroon/40'
            }`}>
            <div className="text-2xl mb-1">{li.emoji}</div>
            <div className={`font-semibold text-sm ${user.lifestyle_type === key ? 'text-white' : 'text-gray-800'}`}>{li.label}</div>
            <div className={`text-xs mt-0.5 ${user.lifestyle_type === key ? 'text-white/70' : 'text-gray-400'}`}>{li.desc}</div>
            {user.lifestyle_type === key && <div className="mt-2 text-xs font-medium">✓ Active</div>}
          </button>
        ))}
      </div>

      {/* Budget Summary */}
      <div className={`bg-gradient-to-r ${info.color} rounded-2xl p-6 text-white`}>
        <h3 className="font-bold text-lg">{info.emoji} {info.label} Budget Plan</h3>
        <p className="text-white/70 text-sm mt-1">Available after fixed costs: <strong>{remaining.toLocaleString()} QAR</strong></p>
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mt-4">
          {Object.entries(s.budget_plan || {}).map(([cat, amount]) => (
            <div key={cat} className="bg-white/15 rounded-xl p-3 text-center">
              <div className="text-xl">{CAT_ICONS[cat] || '📦'}</div>
              <div className="text-xs text-white/70 capitalize mt-1">{cat}</div>
              <div className="font-bold text-sm">{amount.toFixed(0)} QAR</div>
            </div>
          ))}
        </div>
      </div>

      {/* Store Recommendations */}
      {lifestyle && (
        <div className="grid md:grid-cols-2 gap-4">
          {/* Grocery */}
          <div className="card">
            <div className="flex items-center gap-2 mb-4">
              <ShoppingCart size={18} className="text-qatar-maroon" />
              <h3 className="font-bold text-gray-800">Best Grocery Stores</h3>
            </div>
            <div className="space-y-3">
              {lifestyle.grocery_stores?.map((s, i) => (
                <div key={i} className="flex items-start gap-3 p-3 bg-gray-50 rounded-xl">
                  <span className="text-lg">{i === 0 ? '🥇' : i === 1 ? '🥈' : '🥉'}</span>
                  <div className="flex-1 min-w-0">
                    <div className="font-semibold text-sm text-gray-800">{s.name}</div>
                    <div className="text-xs text-gray-500">{s.note}</div>
                  </div>
                  <div className="text-xs font-medium text-qatar-maroon whitespace-nowrap">~{s.avg_monthly} QAR</div>
                </div>
              ))}
            </div>
          </div>

          {/* Gyms */}
          <div className="card">
            <div className="flex items-center gap-2 mb-4">
              <Dumbbell size={18} className="text-qatar-maroon" />
              <h3 className="font-bold text-gray-800">Gym Options</h3>
            </div>
            <div className="space-y-3">
              {lifestyle.gyms?.map((g, i) => (
                <div key={i} className="flex items-start gap-3 p-3 bg-gray-50 rounded-xl">
                  <span className="text-lg">{g.monthly === 0 ? '🆓' : i === 0 ? '⭐' : '✅'}</span>
                  <div className="flex-1 min-w-0">
                    <div className="font-semibold text-sm text-gray-800">{g.name}</div>
                    <div className="text-xs text-gray-500">{g.note}</div>
                  </div>
                  <div className="text-xs font-medium text-qatar-maroon whitespace-nowrap">
                    {g.monthly === 0 ? 'FREE' : `${g.monthly} QAR/mo`}
                  </div>
                </div>
              ))}
            </div>
          </div>

          {/* Transport */}
          <div className="card">
            <div className="flex items-center gap-2 mb-4">
              <Bus size={18} className="text-qatar-maroon" />
              <h3 className="font-bold text-gray-800">Transport Options</h3>
            </div>
            <div className="space-y-3">
              {lifestyle.transport?.map((t, i) => (
                <div key={i} className="flex items-start gap-3 p-3 bg-gray-50 rounded-xl">
                  <span className="text-lg">{t.monthly === 0 ? '🚶' : i === 0 ? '🚇' : '🚗'}</span>
                  <div className="flex-1 min-w-0">
                    <div className="font-semibold text-sm text-gray-800">{t.name}</div>
                    <div className="text-xs text-gray-500">{t.note}</div>
                  </div>
                  <div className="text-xs font-medium text-qatar-maroon whitespace-nowrap">
                    {t.monthly === 0 ? 'FREE' : `~${t.monthly} QAR/mo`}
                  </div>
                </div>
              ))}
            </div>
          </div>

          {/* Meal Plan */}
          <div className="card">
            <div className="flex items-center gap-2 mb-4">
              <Utensils size={18} className="text-qatar-maroon" />
              <h3 className="font-bold text-gray-800">Meal Plan</h3>
            </div>
            {lifestyle.food_plan && (
              <div className="space-y-3">
                <div className="bg-green-50 rounded-xl p-3">
                  <div className="text-xs font-semibold text-green-700 mb-1">Strategy</div>
                  <div className="text-sm text-gray-700">{lifestyle.food_plan.meal_plan}</div>
                  <div className="text-xs text-qatar-maroon font-medium mt-1">Budget: ~{lifestyle.food_plan.budget} QAR/month</div>
                </div>
                <div className="bg-red-50 rounded-xl p-3">
                  <div className="text-xs font-semibold text-red-600 mb-2">❌ Avoid</div>
                  <ul className="space-y-1">
                    {lifestyle.food_plan.avoid?.map((a, i) => (
                      <li key={i} className="text-xs text-gray-600">• {a}</li>
                    ))}
                  </ul>
                </div>
                {lifestyle.food_plan.meals && (
                  <div className="bg-blue-50 rounded-xl p-3">
                    <div className="text-xs font-semibold text-blue-700 mb-2">✅ Recommended Foods</div>
                    <ul className="space-y-1">
                      {lifestyle.food_plan.meals?.slice(0, 4).map((m, i) => (
                        <li key={i} className="text-xs text-gray-600">• {m}</li>
                      ))}
                    </ul>
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  )
}
