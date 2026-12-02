import { useState } from 'react'
import { createUser, getSalaryAdvice } from '../api'
import toast from 'react-hot-toast'

const LIFESTYLES = [
  {
    id: 'cheap',
    label: 'Budget Saver',
    emoji: '💰',
    desc: 'Labor workers, students, low-income. Max savings, minimum spend.',
    color: 'border-green-400 bg-green-50',
    selectedColor: 'border-green-500 bg-green-100',
  },
  {
    id: 'middle',
    label: 'Middle Class',
    emoji: '🏠',
    desc: 'Office workers, professionals, couples. Balanced lifestyle.',
    color: 'border-blue-400 bg-blue-50',
    selectedColor: 'border-blue-500 bg-blue-100',
  },
  {
    id: 'rich',
    label: 'Premium Life',
    emoji: '✨',
    desc: 'Executives, high salary. Luxury lifestyle with premium choices.',
    color: 'border-yellow-400 bg-yellow-50',
    selectedColor: 'border-yellow-500 bg-yellow-100',
  },
]

export default function Setup({ onComplete }) {
  const [step, setStep] = useState(1)
  const [loading, setLoading] = useState(false)
  const [advice, setAdvice] = useState(null)
  const [form, setForm] = useState({
    name: '',
    email: '',
    salary: '',
    rent: '',
    internet: '100',
    mobile: '50',
    lifestyle_type: 'middle',
    goal_savings: '',
  })

  const set = (k, v) => setForm(f => ({ ...f, [k]: v }))

  const checkSalary = async () => {
    if (!form.salary) return
    try {
      const data = await getSalaryAdvice(parseFloat(form.salary))
      setAdvice(data)
      set('lifestyle_type', data.recommended_lifestyle)
    } catch {}
  }

  const handleSubmit = async () => {
    if (!form.name || !form.email || !form.salary) {
      toast.error('Please fill in all required fields')
      return
    }
    setLoading(true)
    try {
      const user = await createUser({
        ...form,
        salary: parseFloat(form.salary),
        rent: parseFloat(form.rent || 0),
        internet: parseFloat(form.internet || 100),
        mobile: parseFloat(form.mobile || 50),
        goal_savings: parseFloat(form.goal_savings || 0),
      })
      toast.success(`Welcome, ${user.name}! 🎉`)
      onComplete(user.id)
    } catch (e) {
      toast.error(e.response?.data?.detail || 'Setup failed. Try again.')
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className="min-h-screen bg-gradient-to-br from-qatar-maroon via-qatar-dark to-gray-900 flex items-center justify-center p-4">
      <div className="bg-white rounded-3xl shadow-2xl w-full max-w-lg overflow-hidden">

        {/* Header */}
        <div className="bg-gradient-to-r from-qatar-maroon to-qatar-dark p-8 text-white text-center">
          <div className="text-5xl mb-3">🇶🇦</div>
          <h1 className="text-2xl font-bold">Qatar Budget AI</h1>
          <p className="text-white/70 text-sm mt-1">Smart Riyal — Your Financial Assistant in Doha</p>
          <div className="flex justify-center gap-2 mt-4">
            {[1, 2, 3].map(i => (
              <div key={i} className={`h-2 rounded-full transition-all ${step >= i ? 'bg-qatar-gold w-8' : 'bg-white/30 w-4'}`} />
            ))}
          </div>
        </div>

        <div className="p-8">
          {step === 1 && (
            <div className="space-y-4">
              <h2 className="text-lg font-bold text-gray-800">Personal Details</h2>
              <div>
                <label className="label">Full Name *</label>
                <input className="input" placeholder="e.g. Ahmed Al-Rashid" value={form.name}
                  onChange={e => set('name', e.target.value)} />
              </div>
              <div>
                <label className="label">Email *</label>
                <input className="input" type="email" placeholder="you@email.com" value={form.email}
                  onChange={e => set('email', e.target.value)} />
              </div>
              <div>
                <label className="label">Monthly Salary (QAR) *</label>
                <input className="input" type="number" placeholder="e.g. 5000" value={form.salary}
                  onChange={e => set('salary', e.target.value)}
                  onBlur={checkSalary} />
                {advice && (
                  <p className="text-xs text-qatar-maroon mt-1.5 font-medium">
                    💡 Based on your salary, we recommend: <strong>{advice.label}</strong> lifestyle
                  </p>
                )}
              </div>
              <button className="btn-primary w-full mt-2" onClick={() => form.name && form.email && form.salary && setStep(2)}>
                Continue →
              </button>
            </div>
          )}

          {step === 2 && (
            <div className="space-y-4">
              <h2 className="text-lg font-bold text-gray-800">Fixed Monthly Costs</h2>
              <div>
                <label className="label">Rent / Accommodation (QAR)</label>
                <input className="input" type="number" placeholder="e.g. 1100 (or 0 if company housing)" value={form.rent}
                  onChange={e => set('rent', e.target.value)} />
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="label">Internet (QAR)</label>
                  <input className="input" type="number" value={form.internet}
                    onChange={e => set('internet', e.target.value)} />
                </div>
                <div>
                  <label className="label">Mobile (QAR)</label>
                  <input className="input" type="number" value={form.mobile}
                    onChange={e => set('mobile', e.target.value)} />
                </div>
              </div>
              <div>
                <label className="label">Monthly Savings Goal (QAR)</label>
                <input className="input" type="number" placeholder="e.g. 500" value={form.goal_savings}
                  onChange={e => set('goal_savings', e.target.value)} />
              </div>
              <div className="flex gap-3">
                <button className="btn-secondary flex-1" onClick={() => setStep(1)}>← Back</button>
                <button className="btn-primary flex-1" onClick={() => setStep(3)}>Continue →</button>
              </div>
            </div>
          )}

          {step === 3 && (
            <div className="space-y-4">
              <h2 className="text-lg font-bold text-gray-800">Choose Your Lifestyle</h2>
              <p className="text-sm text-gray-500">This determines your budget recommendations</p>
              <div className="space-y-3">
                {LIFESTYLES.map(l => (
                  <button key={l.id}
                    onClick={() => set('lifestyle_type', l.id)}
                    className={`w-full text-left p-4 rounded-xl border-2 transition-all ${form.lifestyle_type === l.id ? l.selectedColor + ' border-2' : 'border-gray-200 hover:border-gray-300'}`}>
                    <div className="flex items-center gap-3">
                      <span className="text-2xl">{l.emoji}</span>
                      <div>
                        <div className="font-semibold text-gray-800">{l.label}</div>
                        <div className="text-xs text-gray-500">{l.desc}</div>
                      </div>
                      {form.lifestyle_type === l.id && <span className="ml-auto text-qatar-maroon">✓</span>}
                    </div>
                  </button>
                ))}
              </div>
              <div className="flex gap-3 mt-2">
                <button className="btn-secondary flex-1" onClick={() => setStep(2)}>← Back</button>
                <button className="btn-primary flex-1" onClick={handleSubmit} disabled={loading}>
                  {loading ? 'Setting up...' : 'Start Saving 🚀'}
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  )
}
