import axios from 'axios'

const BASE = '/api'

const api = axios.create({ baseURL: BASE })

// Users
export const createUser = (data) => api.post('/users', data).then(r => r.data)
export const getUser = (id) => api.get(`/users/${id}`).then(r => r.data)
export const updateUser = (id, data) => api.put(`/users/${id}`, data).then(r => r.data)
export const listUsers = () => api.get('/users').then(r => r.data)

// Expenses
export const addExpense = (userId, data) => api.post(`/users/${userId}/expenses`, data).then(r => r.data)
export const getExpenses = (userId, params = {}) =>
  api.get(`/users/${userId}/expenses`, { params }).then(r => r.data)
export const deleteExpense = (expenseId) => api.delete(`/expenses/${expenseId}`).then(r => r.data)

// Report
export const getReport = (userId) => api.get(`/users/${userId}/report`).then(r => r.data)

// Reference
export const getCategories = () => api.get('/categories').then(r => r.data)
export const getLifestyleData = (type) => api.get(`/lifestyle-data/${type}`).then(r => r.data)
export const getSalaryAdvice = (salary) => api.get(`/salary-advice/${salary}`).then(r => r.data)

export default api
