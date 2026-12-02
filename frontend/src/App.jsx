import { useState, useEffect } from 'react'
import { Routes, Route, Navigate } from 'react-router-dom'
import Navbar from './components/Navbar'
import Dashboard from './components/Dashboard'
import ExpenseTracker from './components/ExpenseTracker'
import BudgetPlanner from './components/BudgetPlanner'
import AIAdvisor from './components/AIAdvisor'
import Reports from './components/Reports'
import Setup from './components/Setup'

export default function App() {
  const [userId, setUserId] = useState(() => {
    const saved = localStorage.getItem('qatar_budget_user_id')
    return saved ? parseInt(saved) : null
  })

  const handleSetupComplete = (id) => {
    localStorage.setItem('qatar_budget_user_id', id)
    setUserId(id)
  }

  const handleLogout = () => {
    localStorage.removeItem('qatar_budget_user_id')
    setUserId(null)
  }

  if (!userId) {
    return <Setup onComplete={handleSetupComplete} />
  }

  return (
    <div className="min-h-screen bg-gray-50">
      <Navbar userId={userId} onLogout={handleLogout} />
      <main className="max-w-6xl mx-auto px-4 py-6">
        <Routes>
          <Route path="/" element={<Dashboard userId={userId} />} />
          <Route path="/expenses" element={<ExpenseTracker userId={userId} />} />
          <Route path="/budget" element={<BudgetPlanner userId={userId} />} />
          <Route path="/ai" element={<AIAdvisor userId={userId} />} />
          <Route path="/reports" element={<Reports userId={userId} />} />
          <Route path="*" element={<Navigate to="/" />} />
        </Routes>
      </main>
    </div>
  )
}
