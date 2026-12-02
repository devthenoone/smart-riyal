import { useEffect, useState } from 'react'
import { getReport, getUser } from '../api'
import { Bot, TrendingUp, AlertTriangle, Star, ChevronDown, ChevronUp } from 'lucide-react'

const TYPE_ICONS = { grocery: '🛒', gym: '🏋️', transport: '🚇', food: '🥗' }

function ScoreRing({ score }) {
  const r = 54
  const circ = 2 * Math.PI * r
  const offset = circ - (score / 100) * circ
  const color = score >= 80 ? '#16a34a' : score >= 65 ? '#2563eb' : score >= 50 ? '#ca8a04' : '#dc2626'

  return (
    <div className="relative inline-flex items-center justify-center">
      <svg width="140" height="140" className="-rotate-90">
        <circle cx="70" cy="70" r={r} stroke="#f0f0f0" strokeWidth="12" fill="none" />
        <circle cx="70" cy="70" r={r} stroke={color} strokeWidth="12" fill="none"
          strokeDasharray={circ} strokeDashoffset={offset}
          strokeLinecap="round" style={{ transition: 'stroke-dashoffset 1s ease' }} />
      </svg>
      <div className="absolute text-center">
        <div className="text-3xl font-bold" style={{ color }}>{score}</div>
        <div className="text-xs text-gray-500 font-medium">/ 100</div>
      </div>
    </div>
  )
}

function RecommendationCard({ rec }) {
  const [open, setOpen] = useState(false)
  return (
    <div className="card">
      <button className="w-full flex items-center justify-between" onClick={() => setOpen(o => !o)}>
        <div className="flex items-center gap-3">
          <span className="text-2xl">{TYPE_ICONS[rec.type] || '📌'}</span>
          <div className="text-left">
            <div className="font-semibold text-gray-800">{rec.title}</div>
            <div className="text-xs text-gray-400">{rec.items?.length} options available</div>
          </div>
        </div>
        {open ? <ChevronUp size={16} className="text-gray-400" /> : <ChevronDown size={16} className="text-gray-400" />}
      </button>
      {open && (
        <div className="mt-4 space-y-2">
          {rec.items?.map((item, i) => (
            <div key={i} className="flex items-start gap-3 p-3 bg-gray-50 rounded-xl">
              <span className="text-base">{i === 0 ? '⭐' : '✅'}</span>
              <div className="flex-1">
                <div className="font-medium text-sm text-gray-800">{item.name}</div>
                <div className="text-xs text-gray-500">{item.detail}</div>
              </div>
              <div className="text-xs font-semibold text-qatar-maroon whitespace-nowrap">{item.cost}</div>
            </div>
          ))}
        </div>
      )}
    </div>
  )
}

export default function AIAdvisor({ userId }) {
  const [report, setReport] = useState(null)
  const [user, setUser] = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    Promise.all([getReport(userId), getUser(userId)])
      .then(([r, u]) => { setReport(r); setUser(u) })
      .finally(() => setLoading(false))
  }, [userId])

  if (loading) return (
    <div className="flex items-center justify-center h-64">
      <div className="w-8 h-8 border-4 border-qatar-maroon border-t-transparent rounded-full animate-spin" />
    </div>
  )

  if (!report || !user) return null

  const { monthly_summary: s, predictions, recommendations, score, score_label } = report
  const scoreColor = score >= 80 ? 'text-green-600' : score >= 65 ? 'text-blue-600' : score >= 50 ? 'text-yellow-600' : 'text-red-600'

  return (
    <div className="space-y-6">
      <div className="flex items-center gap-3">
        <div className="p-2 bg-qatar-maroon rounded-xl">
          <Bot size={22} className="text-white" />
        </div>
        <div>
          <h2 className="text-xl font-bold text-gray-800">AI Financial Advisor</h2>
          <p className="text-sm text-gray-500">Personalized analysis for your Qatar lifestyle</p>
        </div>
      </div>

      {/* Score Section */}
      <div className="card">
        <div className="flex flex-col sm:flex-row items-center gap-6">
          <ScoreRing score={score} />
          <div className="flex-1">
            <div className="text-lg font-bold text-gray-800 mb-1">
              Financial Health Score
            </div>
            <div className={`text-2xl font-bold mb-3 ${scoreColor}`}>{score_label}</div>
            <div className="grid grid-cols-2 gap-3">
              <div className="bg-gray-50 rounded-xl p-3">
                <div className="text-xs text-gray-500">Savings Rate</div>
                <div className={`font-bold text-lg ${s.savings_rate >= 20 ? 'text-green-600' : s.savings_rate >= 10 ? 'text-yellow-600' : 'text-red-600'}`}>
                  {s.savings_rate}%
                </div>
              </div>
              <div className="bg-gray-50 rounded-xl p-3">
                <div className="text-xs text-gray-500">Monthly Savings</div>
                <div className="font-bold text-lg text-gray-800">{s.total_savings.toLocaleString()} QAR</div>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Spending Projection */}
      {predictions && predictions.projected_total > 0 && (
        <div className="card border-l-4 border-l-blue-400">
          <div className="flex items-center gap-2 mb-3">
            <TrendingUp size={16} className="text-blue-500" />
            <h3 className="font-bold text-gray-800">Month-End Projection</h3>
          </div>
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
            <div className="text-center">
              <div className="text-xl font-bold text-gray-800">{predictions.spent_so_far?.toLocaleString()} QAR</div>
              <div className="text-xs text-gray-400">Spent So Far</div>
            </div>
            <div className="text-center">
              <div className={`text-xl font-bold ${predictions.projected_total > s.remaining_income ? 'text-red-600' : 'text-green-600'}`}>
                {predictions.projected_total?.toLocaleString()} QAR
              </div>
              <div className="text-xs text-gray-400">Projected Total</div>
            </div>
            <div className="text-center">
              <div className="text-xl font-bold text-gray-800">{predictions.daily_rate?.toFixed(0)} QAR</div>
              <div className="text-xs text-gray-400">Daily Average</div>
            </div>
            <div className="text-center">
              <div className="text-xl font-bold text-gray-800">{predictions.days_remaining}</div>
              <div className="text-xs text-gray-400">Days Left</div>
            </div>
          </div>
          {predictions.projected_total > s.remaining_income && (
            <div className="mt-3 bg-red-50 rounded-xl p-3 text-sm text-red-700">
              ⚠️ At this rate, you will exceed your available income by <strong>{(predictions.projected_total - s.remaining_income).toFixed(0)} QAR</strong>. Reduce spending now.
            </div>
          )}
        </div>
      )}

      {/* Warnings */}
      {s.warnings?.length > 0 && (
        <div className="card border-l-4 border-l-red-400">
          <div className="flex items-center gap-2 mb-3">
            <AlertTriangle size={16} className="text-red-500" />
            <h3 className="font-bold text-gray-800">Spending Alerts</h3>
          </div>
          <div className="space-y-2">
            {s.warnings.map((w, i) => (
              <div key={i} className="bg-red-50 rounded-xl px-4 py-3 text-sm text-gray-700">{w}</div>
            ))}
          </div>
        </div>
      )}

      {/* AI Tips */}
      {s.tips?.length > 0 && (
        <div className="card border-l-4 border-l-qatar-gold">
          <div className="flex items-center gap-2 mb-3">
            <Star size={16} className="text-qatar-gold" />
            <h3 className="font-bold text-gray-800">Smart Money Tips for Qatar</h3>
          </div>
          <div className="space-y-2">
            {s.tips.map((t, i) => (
              <div key={i} className="bg-yellow-50 rounded-xl px-4 py-3 text-sm text-gray-700 flex gap-2">
                <span className="text-qatar-gold font-bold">{i + 1}.</span>
                <span>{t}</span>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Recommendations */}
      {recommendations?.length > 0 && (
        <div>
          <h3 className="font-bold text-gray-800 mb-3">📍 Qatar Recommendations for You</h3>
          <div className="space-y-3">
            {recommendations.map((rec, i) => <RecommendationCard key={i} rec={rec} />)}
          </div>
        </div>
      )}
    </div>
  )
}
