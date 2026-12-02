import { useEffect, useState } from 'react'
import { getExpenses, addExpense, deleteExpense, getCategories } from '../api'
import toast from 'react-hot-toast'
import { Plus, Trash2, Calendar, Tag } from 'lucide-react'
import { format } from 'date-fns'

const QUICK_EXPENSES = [
  { label: 'Karak', amount: 2, category: 'Food & Groceries' },
  { label: 'Lunch', amount: 15, category: 'Restaurants & Delivery' },
  { label: 'Uber', amount: 22, category: 'Transport' },
  { label: 'Talabat', amount: 40, category: 'Restaurants & Delivery' },
  { label: 'Metro', amount: 4, category: 'Transport' },
  { label: 'Groceries', amount: 100, category: 'Food & Groceries' },
]

const CATEGORY_COLORS = {
  'Food & Groceries': 'bg-green-100 text-green-700',
  'Restaurants & Delivery': 'bg-orange-100 text-orange-700',
  'Transport': 'bg-blue-100 text-blue-700',
  'Gym & Sports': 'bg-purple-100 text-purple-700',
  'Clothing & Shopping': 'bg-pink-100 text-pink-700',
  'Entertainment': 'bg-yellow-100 text-yellow-700',
  'Skincare & Personal Care': 'bg-rose-100 text-rose-700',
  'Utilities': 'bg-gray-100 text-gray-700',
  'Healthcare': 'bg-red-100 text-red-700',
  'Education': 'bg-indigo-100 text-indigo-700',
  'Savings': 'bg-emerald-100 text-emerald-700',
  'Other': 'bg-slate-100 text-slate-700',
}

export default function ExpenseTracker({ userId }) {
  const [expenses, setExpenses] = useState([])
  const [categories, setCategories] = useState([])
  const [loading, setLoading] = useState(true)
  const [showForm, setShowForm] = useState(false)
  const [form, setForm] = useState({ category: 'Food & Groceries', description: '', amount: '' })

  const fetchExpenses = async () => {
    const now = new Date()
    const data = await getExpenses(userId, { month: now.getMonth() + 1, year: now.getFullYear() })
    setExpenses(data)
  }

  useEffect(() => {
    Promise.all([fetchExpenses(), getCategories().then(d => setCategories(d.categories))])
      .finally(() => setLoading(false))
  }, [userId])

  const set = (k, v) => setForm(f => ({ ...f, [k]: v }))

  const handleAdd = async () => {
    if (!form.amount || parseFloat(form.amount) <= 0) {
      toast.error('Enter a valid amount')
      return
    }
    try {
      await addExpense(userId, { ...form, amount: parseFloat(form.amount) })
      toast.success('Expense added ✓')
      setForm({ category: 'Food & Groceries', description: '', amount: '' })
      setShowForm(false)
      fetchExpenses()
    } catch {
      toast.error('Failed to add expense')
    }
  }

  const handleDelete = async (id) => {
    try {
      await deleteExpense(id)
      toast.success('Removed')
      setExpenses(e => e.filter(x => x.id !== id))
    } catch {
      toast.error('Failed to delete')
    }
  }

  const handleQuick = async (q) => {
    try {
      await addExpense(userId, { category: q.category, description: q.label, amount: q.amount })
      toast.success(`${q.label} added — ${q.amount} QAR`)
      fetchExpenses()
    } catch {
      toast.error('Failed')
    }
  }

  const total = expenses.reduce((s, e) => s + e.amount, 0)

  if (loading) return (
    <div className="flex items-center justify-center h-64">
      <div className="w-8 h-8 border-4 border-qatar-maroon border-t-transparent rounded-full animate-spin" />
    </div>
  )

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-xl font-bold text-gray-800">Expense Tracker</h2>
          <p className="text-sm text-gray-500">{new Date().toLocaleDateString('en-GB', { month: 'long', year: 'numeric' })}</p>
        </div>
        <button className="btn-primary flex items-center gap-2" onClick={() => setShowForm(s => !s)}>
          <Plus size={16} /> Add Expense
        </button>
      </div>

      {/* Quick Add */}
      <div className="card">
        <h3 className="text-sm font-semibold text-gray-700 mb-3">⚡ Quick Add</h3>
        <div className="flex flex-wrap gap-2">
          {QUICK_EXPENSES.map(q => (
            <button key={q.label} onClick={() => handleQuick(q)}
              className="px-3 py-1.5 bg-gray-100 hover:bg-qatar-cream text-gray-700 text-sm rounded-lg transition-colors">
              {q.label} <span className="text-qatar-maroon font-semibold">{q.amount} QAR</span>
            </button>
          ))}
        </div>
      </div>

      {/* Add Form */}
      {showForm && (
        <div className="card border-2 border-qatar-maroon/20">
          <h3 className="font-semibold text-gray-800 mb-4">New Expense</h3>
          <div className="grid sm:grid-cols-3 gap-3">
            <div>
              <label className="label">Category</label>
              <select className="input" value={form.category} onChange={e => set('category', e.target.value)}>
                {categories.map(c => <option key={c}>{c}</option>)}
              </select>
            </div>
            <div>
              <label className="label">Description</label>
              <input className="input" placeholder="e.g. Karak at Al Meera" value={form.description}
                onChange={e => set('description', e.target.value)} />
            </div>
            <div>
              <label className="label">Amount (QAR)</label>
              <input className="input" type="number" placeholder="0.00" value={form.amount}
                onChange={e => set('amount', e.target.value)}
                onKeyDown={e => e.key === 'Enter' && handleAdd()} />
            </div>
          </div>
          <div className="flex gap-3 mt-4">
            <button className="btn-primary" onClick={handleAdd}>Add Expense</button>
            <button className="btn-secondary" onClick={() => setShowForm(false)}>Cancel</button>
          </div>
        </div>
      )}

      {/* Summary */}
      <div className="grid grid-cols-2 gap-4">
        <div className="card text-center">
          <div className="text-2xl font-bold text-qatar-maroon">{total.toLocaleString()} QAR</div>
          <div className="text-xs text-gray-500 mt-1">Total This Month</div>
        </div>
        <div className="card text-center">
          <div className="text-2xl font-bold text-gray-800">{expenses.length}</div>
          <div className="text-xs text-gray-500 mt-1">Transactions</div>
        </div>
      </div>

      {/* Expense List */}
      <div className="card">
        <h3 className="font-bold text-gray-800 mb-4">This Month's Expenses</h3>
        {expenses.length === 0 ? (
          <div className="text-center py-10 text-gray-400">
            <p className="text-4xl mb-2">📋</p>
            <p>No expenses yet. Start adding!</p>
          </div>
        ) : (
          <div className="space-y-2">
            {expenses.map(exp => (
              <div key={exp.id} className="flex items-center gap-3 p-3 hover:bg-gray-50 rounded-xl group transition-colors">
                <div className="flex-1 min-w-0">
                  <div className="flex items-center gap-2 flex-wrap">
                    <span className={`badge ${CATEGORY_COLORS[exp.category] || 'bg-gray-100 text-gray-600'}`}>
                      <Tag size={10} className="mr-1" />{exp.category}
                    </span>
                    {exp.description && <span className="text-sm text-gray-700">{exp.description}</span>}
                  </div>
                  <div className="flex items-center gap-1 mt-0.5 text-xs text-gray-400">
                    <Calendar size={10} />
                    {format(new Date(exp.date), 'dd MMM yyyy, HH:mm')}
                  </div>
                </div>
                <div className="font-bold text-gray-800 whitespace-nowrap">{exp.amount.toLocaleString()} QAR</div>
                <button onClick={() => handleDelete(exp.id)}
                  className="opacity-0 group-hover:opacity-100 p-1.5 text-red-400 hover:text-red-600 hover:bg-red-50 rounded-lg transition-all">
                  <Trash2 size={14} />
                </button>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  )
}
