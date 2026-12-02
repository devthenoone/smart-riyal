// ── Server URL ────────────────────────────────────────────────────────────────
// Running in Capacitor (Android/iOS): reads from localStorage for custom server
// Running in browser: defaults to localhost:8000
const _savedServer = typeof localStorage !== 'undefined' && localStorage.getItem('qb_server')
// iOS simulator uses the Mac's local network IP (not localhost)
const _isCapacitor = typeof window !== 'undefined' && !!window.Capacitor?.isNativePlatform?.()
const API = _savedServer || (_isCapacitor ? 'http://192.168.110.115:8000' : 'http://localhost:8000')

const ICONS = {
  dashboard:  '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><rect width="7" height="9" x="3" y="3" rx="1"/><rect width="7" height="5" x="14" y="3" rx="1"/><rect width="7" height="9" x="14" y="12" rx="1"/><rect width="7" height="5" x="3" y="16" rx="1"/></svg>',
  creditcard: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><rect width="20" height="14" x="2" y="5" rx="2"/><line x1="2" x2="22" y1="10" y2="10"/></svg>',
  piechart:   '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M21.21 15.89A10 10 0 1 1 8 2.83"/><path d="M22 12A10 10 0 0 0 12 2v10z"/></svg>',
  bot:        '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M12 8V4H8"/><rect width="16" height="12" x="4" y="8" rx="2"/><path d="M2 14h2M20 14h2M15 13v2M9 13v2"/></svg>',
  barchart:   '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><line x1="18" x2="18" y1="20" y2="10"/><line x1="12" x2="12" y1="20" y2="4"/><line x1="6" x2="6" y1="20" y2="14"/></svg>',
  message:    '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="m3 21 1.9-5.7a8.5 8.5 0 1 1 3.8 3.8z"/></svg>',
  ticket:     '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M2 9a3 3 0 0 1 0 6v2a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-2a3 3 0 0 1 0-6V7a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2Z"/><path d="M13 5v2M13 17v2M13 11v2"/></svg>',
  crown:      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="m2 4 3 12h14l3-12-6 7-4-7-4 7-6-7z"/><path d="M5 20h14"/></svg>',
  loans:      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12V22H4V12"/><path d="M22 7H2v5h20V7z"/><path d="M12 22V7"/><path d="M12 7H7.5a2.5 2.5 0 0 1 0-5C11 2 12 7 12 7z"/><path d="M12 7h4.5a2.5 2.5 0 0 0 0-5C13 2 12 7 12 7z"/></svg>',
  projects:   '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 7V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v2"/><line x1="12" y1="12" x2="12" y2="16"/><line x1="10" y1="14" x2="14" y2="14"/></svg>',
}

function qatarBudget() {
  return {
    // ── Navigation ─────────────────────────────────────────────────────────
    page: 'dashboard',
    userId: localStorage.getItem('qb_user_id') ? parseInt(localStorage.getItem('qb_user_id')) : null,
    apiBase: API,

    // ── Core Data ──────────────────────────────────────────────────────────
    user: null,
    report: null,
    expenses: [],
    categories: [],
    lifestyleData: null,
    loading: false,

    // ── Expense month filter ───────────────────────────────────────────────
    expenseMonth: new Date().getMonth() + 1,   // 1-12
    expenseYear:  new Date().getFullYear(),
    expensesLoading: false,

    // ── Setup ──────────────────────────────────────────────────────────────
    setupStep: 1,
    setupLoading: false,
    setupError: '',
    salaryAdvice: '',
    form: {
      name: '', email: '', password: '', salary: '', rent: '0',
      internet: '100', mobile: '50', lifestyle_type: 'middle', goal_savings: '0'
    },

    // ── Expense Form ───────────────────────────────────────────────────────
    showExpenseForm: false,
    expenseForm: { category: 'Food & Groceries', description: '', amount: '' },

    // ── Chat ───────────────────────────────────────────────────────────────
    chatMessages: [],
    chatInput: '',
    chatLoading: false,
    quickQuestions: [
      'Can I afford a new iPhone this month?',
      'How much can I save by cutting Talabat orders?',
      'Is my gym expense too high for my salary?',
      'What\'s the cheapest way to eat healthy in Qatar?',
      'How can I reach my savings goal faster?',
      'Am I spending too much on transport?',
      'Can I afford a weekend trip to Dubai?',
      'What should I cut to save 500 QAR more?',
    ],

    // ── Receipt / Invoice Scanner ──────────────────────────────────────────
    scannerOpen: false,
    scanMode: 'receipt',   // 'receipt' | 'invoice'
    scanLoading: false,
    scanResult: null,
    scanExpense: {},

    // ── Currency ───────────────────────────────────────────────────────────
    selectedCurrency: localStorage.getItem('qb_currency') || 'QAR',
    currencies: [],
    rateCache: {},

    // ── Settings ───────────────────────────────────────────────────────────
    settingsForm: { notification_email: '', email_alerts: 'false', phone: '' },
    settingsMsg: '',
    profileForm: { salary: '', rent: '', goal_savings: '', lifestyle_type: 'middle' },
    profileMsg: '',
    // SMS auto-tracking
    testSmsText:   '',
    smsTestResult: null,

    // ── Mobile / Capacitor ────────────────────────────────────────────────
    isNative:       !!window.Capacitor,   // true when running as Android/iOS app
    serverUrl:      localStorage.getItem('qb_server') || 'http://localhost:8000',
    serverUrlInput: localStorage.getItem('qb_server') || '',
    nativeSmsActive: false,               // true once SMS listener is running
    nativeSmsPermission: 'unknown',       // 'granted' | 'denied' | 'unknown'
    biometricAvailable: false,

    // ── Splash screen ─────────────────────────────────────────────────────
    // Splash is handled by pure JS (#sr-splash element), not Alpine

    // ── Theme ──────────────────────────────────────────────────────────────
    dark: localStorage.getItem('qb_dark') === 'true',
    sidebarOpen: false,

    // ── Auth / Session ─────────────────────────────────────────────────────
    showSetup:      !localStorage.getItem('qb_user_id'), // show auth immediately when not logged in
    authMode:       'login',  // default to login tab (was signup when landing page was present)
    loginForm:      { email: '', password: '' },
    loginError:     '',
    loginLoading:   false,
    showLoginPass:  false,
    googleHint:     false,    // true = pulse Google button (Google-only account error)
    token:          localStorage.getItem('qb_token') || null,
    needsSetup:     false,    // true = Google user who needs financial setup
    googleUser:     null,     // temp: Google profile during setup
    googleClientId: '',       // loaded from /config
    // Forgot / reset password
    forgotEmail:    '',
    forgotMsg:      '',
    forgotSuccess:  false,
    forgotLoading:  false,
    resetPassword:  '',
    resetToken:     '',

    // ── Subscription ───────────────────────────────────────────────────────
    subscription:      null,
    subscriptionLoaded: false,
    subscribeLoading:  false,
    subscribeError:    '',
    subscribeMonths:   1,

    // ── Usage / Free-Pro Gating ────────────────────────────────────────────
    usageStats:         null,
    showUpgradeModal:   false,
    upgradeModalFor:    '',
    upgradeModalMsg:    '',

    // ── Lottery ────────────────────────────────────────────────────────────
    lottery:       null,
    lotteryTickets: null,
    lotteryQty:    1,
    lotteryLoading: false,

    // ── Location Deals ─────────────────────────────────────────────────────
    locationOpen: false,
    locationDeals: null,
    locationLoading: false,
    locationError: '',
    areas: [],
    selectedArea: '',

    // ── Loans ──────────────────────────────────────────────────────────────
    loans: [],
    loansLoading: false,
    loanForm: { loan_type: 'given', person_name: '', amount: '', description: '', due_date: '' },
    showLoanForm: false,
    loanEditId: null,
    loanPayForm: { amount_paid: '', loan_id: null, note: '' },
    showLoanPayModal: false,
    expandedLoanId: null,
    loanSpendForm: { loan_id: null, amount: '', note: '' },
    showLoanSpendModal: false,
    expandedLoanSpendId: null,   // toggles spend history

    // ── Projects ───────────────────────────────────────────────────────────
    projects: [],
    projectForm: { project_name: '', client_name: '', description: '', contract_amount: '', start_date: '', deadline: '' },
    showProjectForm: false,
    projectEditId: null,
    projectPayForm: { project_id: null, amount: '', note: '' },
    showProjectPayModal: false,
    expandedProjectId: null,
    projExpenseForm: { project_id: null, amount: '', note: '' },
    showProjExpenseModal: false,
    expandedProjExpenseId: null, // toggles expense history

    // ── Toast ──────────────────────────────────────────────────────────────
    toast: { show: false, message: '' },
    _charts: {},

    // ── Static Data ────────────────────────────────────────────────────────
    lifestyleOptions: [
      { id: 'cheap',  emoji: '💰', label: 'Budget Saver',  desc: 'Labor, students, low-income. Max savings.' },
      { id: 'middle', emoji: '🏠', label: 'Middle Class',  desc: 'Office workers, professionals. Balanced.' },
      { id: 'rich',   emoji: '✨', label: 'Premium Life',  desc: 'Executives, high salary. Premium choices.' },
    ],

    // ── Landing Page Data ─────────────────────────────────────────────────
    lpFeatures: [
      {
        icon: `<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path d="M12 2L14.12 9.88L22 12L14.12 14.12L12 22L9.88 14.12L2 12L9.88 9.88Z" fill="currentColor"/><path d="M19 3L19.85 5.15L22 6L19.85 6.85L19 9L18.15 6.85L16 6L18.15 5.15Z" fill="currentColor" opacity="0.7"/><circle cx="5.5" cy="19.5" r="1.5" fill="currentColor" opacity="0.5"/></svg>`,
        color: '#8D1B3D', title: 'AI Financial Advisor',
        desc: 'Personalised savings advice from Google Gemini AI, based on your actual Qatar spending patterns.',
        bg: 'rgba(141,27,61,0.08)', ibg: 'rgba(141,27,61,0.16)'
      },
      {
        icon: `<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path d="M20 7h-3L15.5 5h-7L7 7H4a2 2 0 0 0-2 2v10a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2z" fill="currentColor"/><circle cx="12" cy="13.5" r="4" fill="white" opacity="0.9"/><circle cx="12" cy="13.5" r="2.5" fill="currentColor"/><circle cx="12" cy="13.5" r="1" fill="white" opacity="0.6"/><circle cx="18" cy="10" r="1.2" fill="white" opacity="0.65"/></svg>`,
        color: '#2563eb', title: 'Receipt Scanner',
        desc: 'Snap a photo of any Qatar receipt — the AI reads it and logs the expense automatically.',
        bg: 'rgba(37,99,235,0.06)', ibg: 'rgba(37,99,235,0.13)'
      },
      {
        icon: `<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path d="M21 3H3a1 1 0 0 0-1 1v13a1 1 0 0 0 1 1h5.5L12 22l3.5-4H21a1 1 0 0 0 1-1V4a1 1 0 0 0-1-1z" fill="currentColor"/><circle cx="8" cy="10.5" r="1.5" fill="white"/><circle cx="12" cy="10.5" r="1.5" fill="white"/><circle cx="16" cy="10.5" r="1.5" fill="white"/></svg>`,
        color: '#7c3aed', title: 'AI Chat',
        desc: 'Ask questions like “Can I afford a trip to Dubai?” and get instant, personalised answers in QAR.',
        bg: 'rgba(124,58,237,0.06)', ibg: 'rgba(124,58,237,0.13)'
      },
      {
        icon: `<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><rect x="3" y="11" width="4.5" height="10" rx="1.5" fill="currentColor"/><rect x="9.75" y="6.5" width="4.5" height="14.5" rx="1.5" fill="currentColor"/><rect x="16.5" y="3" width="4.5" height="18" rx="1.5" fill="currentColor"/><rect x="2" y="21.5" width="20" height="1.5" rx="0.75" fill="currentColor"/></svg>`,
        color: '#059669', title: 'Smart Reports',
        desc: 'Visual breakdowns of your spending by category with monthly trends and savings projections.',
        bg: 'rgba(5,150,105,0.06)', ibg: 'rgba(5,150,105,0.13)'
      },
      {
        icon: `<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path d="M12 2a7.5 7.5 0 0 0-7.5 7.5c0 5.5 7.5 12.5 7.5 12.5s7.5-7 7.5-12.5A7.5 7.5 0 0 0 12 2z" fill="currentColor"/><circle cx="12" cy="9.5" r="3" fill="white"/><circle cx="12" cy="9.5" r="1.3" fill="currentColor" opacity="0.4"/></svg>`,
        color: '#d97706', title: 'Qatar Deals Finder',
        desc: 'Find the cheapest groceries, food and gyms near your location anywhere in Doha.',
        bg: 'rgba(217,119,6,0.07)', ibg: 'rgba(217,119,6,0.15)'
      },
      {
        icon: `<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path d="M4 5Q2 5 2 7L2 9.5A2.5 2.5 0 0 0 2 14.5L2 17Q2 19 4 19L20 19Q22 19 22 17L22 14.5A2.5 2.5 0 0 1 22 9.5L22 7Q22 5 20 5Z" fill="currentColor"/><path d="M12 9L12.9 11.7L15.8 11.8L13.5 13.5L14.4 16.2L12 14.6L9.7 16.2L10.5 13.5L8.2 11.8L11.1 11.7Z" fill="white" opacity="0.9"/></svg>`,
        color: '#ea580c', title: 'Lottery Draws',
        desc: 'Buy 1 QAR tickets for prize draws — current prize is an iPhone 17 Pro Max worth 6,500 QAR.',
        bg: 'rgba(234,88,12,0.06)', ibg: 'rgba(234,88,12,0.13)'
      },
    ],
    lpSteps: [
      {
        num: '01',
        icon: `<svg viewBox="0 0 24 24" width="26" height="26" xmlns="http://www.w3.org/2000/svg"><circle cx="12" cy="8" r="4.5" fill="currentColor"/><path d="M12 14C7.03 14 3 18.03 3 23H21C21 18.03 16.97 14 12 14Z" fill="currentColor"/></svg>`,
        title: 'Create your profile',
        desc: 'Enter your salary, rent, and lifestyle preference. Takes 60 seconds. Sign in with Google for instant setup.'
      },
      {
        num: '02',
        icon: `<svg viewBox="0 0 24 24" width="26" height="26" xmlns="http://www.w3.org/2000/svg"><rect x="2" y="5" width="20" height="15" rx="2.5" fill="currentColor"/><rect x="2" y="9.5" width="20" height="3" fill="white" opacity="0.22"/><rect x="5" y="15" width="6" height="2" rx="1" fill="white" opacity="0.7"/><rect x="13" y="15" width="4" height="2" rx="1" fill="white" opacity="0.5"/></svg>`,
        title: 'Log your expenses',
        desc: 'Add expenses manually, use quick-add buttons for common Qatar expenses, or just scan your receipt.'
      },
      {
        num: '03',
        icon: `<svg viewBox="0 0 24 24" width="26" height="26" xmlns="http://www.w3.org/2000/svg"><path d="M14 2L6 13H12L10 22L18 11H12Z" fill="currentColor"/></svg>`,
        title: 'Let AI do the work',
        desc: 'Smart Riyal analyses your spending, spots patterns, and gives you a personalised savings plan each month.'
      },
    ],
    lpPlanFeatures: [
      'AI Financial Advisor (Gemini powered)',
      'Receipt Scanner — snap & log',
      'AI Chat — ask anything in QAR',
      'Smart budget reports & charts',
      'Qatar location deals finder',
      'Lottery draw access (1 QAR/ticket)',
      'Google Sign-In & secure sessions',
      'Multi-currency display (20+ currencies)',
    ],

    navLinks: [
      { id: 'dashboard', iconKey: 'dashboard',  label: 'Dashboard',  pro: false },
      { id: 'expenses',  iconKey: 'creditcard', label: 'Expenses',   pro: false },
      { id: 'budget',    iconKey: 'piechart',   label: 'Budget',     pro: false },
      { id: 'loans',     iconKey: 'loans',      label: 'Loans',      pro: false },
      { id: 'projects',  iconKey: 'projects',   label: 'Projects',   pro: false },
      { id: 'ai',        iconKey: 'bot',        label: 'AI Advisor', pro: false, limited: true },
      { id: 'chat',      iconKey: 'message',    label: 'AI Chat',    pro: false, limited: true },
      { id: 'reports',   iconKey: 'barchart',   label: 'Reports',    pro: false },
      { id: 'lottery',   iconKey: 'ticket',     label: 'Lottery 🎰', pro: true  },
    ],

    quickItems: [
      { label: 'Breakfast', amount: 8,   category: 'Breakfast' },
      { label: 'Lunch',     amount: 15,  category: 'Lunch' },
      { label: 'Dinner',    amount: 25,  category: 'Dinner' },
      { label: 'Karak',     amount: 2,   category: 'Food & Groceries' },
      { label: 'Uber',      amount: 22,  category: 'Transport' },
      { label: 'Talabat',   amount: 40,  category: 'Restaurants & Delivery' },
      { label: 'Metro',     amount: 4,   category: 'Transport' },
      { label: 'Groceries',amount: 100, category: 'Food & Groceries' },
      { label: 'Gym',      amount: 200, category: 'Gym & Sports' },
      { label: 'Coffee',   amount: 15,  category: 'Restaurants & Delivery' },
    ],

    // ══════════════════════════════════════════════════════════════════════
    // INIT
    // ══════════════════════════════════════════════════════════════════════

    async init() {
      this.dark = localStorage.getItem('qb_dark') === 'true'
      document.documentElement.classList.toggle('dark', this.dark)
      // Splash is handled by pure JS above — tell it to dismiss when app is ready
      // Restore saved token
      const savedToken = localStorage.getItem('qb_token')
      if (savedToken && !this.token) this.token = savedToken
      // Check for password-reset token in URL (?reset_token=xxx)
      const urlParams = new URLSearchParams(window.location.search)
      const resetTok = urlParams.get('reset_token')
      if (resetTok) {
        this.resetToken  = resetTok
        this.authMode    = 'reset'
        this.showSetup   = true
        this.forgotMsg   = ''
        this.forgotSuccess = false
      }
      // Expose file upload handlers globally so plain <input onchange> can call them
      window._qbHandleReceipt = (e) => this.handleReceiptUpload(e)
      window._qbHandleInvoice = (e) => this.handleInvoiceUpload(e)
      // ── Native (Capacitor) boot ─────────────────────────────────────────
      if (this.isNative) {
        await this.initNative()
      }
      await Promise.all([this.loadCurrencies(), this.loadAreas(), this.loadConfig()])
      if (this.userId && !resetTok) {
        await this.loadAll()
        await Promise.all([this.loadSubscription(), this.loadLottery(), this.loadLoans(), this.loadProjects(), this.loadUsageStats()])
        // Don't force-redirect — free users can use the app with limits
        if (this.isNative && this.userId) {
          await this.startNativeSms()
          await this.initPushNotifications()
        }
      }
      // Splash is dismissed by its own 2.4s JS timer (see #sr-splash in HTML)
    },

    // ── Native init (Capacitor only) ───────────────────────────────────────
    async initNative() {
      try {
        // Style the status bar (brand red)
        const { StatusBar } = Capacitor.Plugins
        if (StatusBar) {
          await StatusBar.setBackgroundColor({ color: '#8D1B3D' }).catch(() => {})
          await StatusBar.setStyle({ style: 'DARK' }).catch(() => {})
        }
        // Hide splash screen
        const { SplashScreen } = Capacitor.Plugins
        if (SplashScreen) await SplashScreen.hide().catch(() => {})
        // NOTE: Biometric check moved to post-login to avoid triggering
        // iOS permission dialogs (Face ID / notification) at app start.
        // See: checkBiometricPostLogin()
      } catch (e) {
        console.warn('Native init error:', e)
      }
    },

    // ── Biometric check (called AFTER login, not at boot) ─────────────────
    async checkBiometricPostLogin() {
      if (!this.isNative) return
      try {
        const { BiometricAuth } = Capacitor.Plugins
        if (BiometricAuth) {
          const bio = await BiometricAuth.checkBiometry().catch(() => null)
          this.biometricAvailable = bio?.isAvailable || false
        }
      } catch (e) {
        console.warn('Biometric check error:', e)
      }
    },

    // ── Native SMS listener (Android only) ────────────────────────────────
    async startNativeSms() {
      if (!this.isNative || !Capacitor.Plugins.SmsPlugin) return
      const { SmsPlugin } = Capacitor.Plugins
      try {
        // Request permission
        const perm = await SmsPlugin.requestPermission()
        this.nativeSmsPermission = perm.granted ? 'granted' : 'denied'
        if (!perm.granted) return

        // Start listening
        await SmsPlugin.startListening()
        this.nativeSmsActive = true

        // Listen for incoming SMS events
        SmsPlugin.addListener('smsReceived', async (data) => {
          if (!data?.text || !this.userId) return
          try {
            const res = await this.api('POST', `/users/${this.userId}/sms/parse`, {
              sms_text: data.text
            })
            // Save background credentials for when app is closed
            this.saveNativeCredentials()
            // Vibrate + toast
            Capacitor.Plugins.Haptics?.vibrate()
            this.showToast(`📱 Auto-entry: ${res.parsed.amount} QAR at ${res.parsed.merchant}`)
            await this.loadAll()
            // Show local notification
            this.showLocalNotification(
              '📱 New Expense Detected',
              `${res.parsed.amount} QAR at ${res.parsed.merchant} (${res.parsed.category})`
            )
          } catch (e) {
            // Not a bank SMS — ignore silently
          }
        })

        // Save credentials so background receiver can work when app is closed
        this.saveNativeCredentials()
      } catch (e) {
        console.warn('SMS listener error:', e)
      }
    },

    saveNativeCredentials() {
      if (!this.isNative || !this.user?.sms_key) return
      // Store server URL + sms_key in localStorage so SmsBroadcastReceiver can read them
      // (the Java code reads SharedPreferences, which Capacitor Preferences maps to)
      const { Preferences } = Capacitor.Plugins
      if (Preferences) {
        Preferences.set({ key: 'sms_key',    value: this.user.sms_key })
        Preferences.set({ key: 'server_url', value: localStorage.getItem('qb_server') || 'http://10.0.2.2:8000' })
      }
    },

    // ── Push Notifications ─────────────────────────────────────────────────
    async initPushNotifications() {
      if (!this.isNative || !Capacitor.Plugins.PushNotifications) return
      const { PushNotifications } = Capacitor.Plugins
      try {
        const perm = await PushNotifications.requestPermissions()
        if (perm.receive !== 'granted') return
        await PushNotifications.register()
        PushNotifications.addListener('registration', (token) => {
          // TODO: send token to backend to enable server-push budget alerts
          console.log('Push token:', token.value)
        })
        PushNotifications.addListener('pushNotificationReceived', (notif) => {
          this.showToast(notif.title + ': ' + notif.body)
        })
      } catch (e) {
        console.warn('Push notification init error:', e)
      }
    },

    async showLocalNotification(title, body) {
      if (!this.isNative || !Capacitor.Plugins.LocalNotifications) return
      const { LocalNotifications } = Capacitor.Plugins
      try {
        await LocalNotifications.schedule({
          notifications: [{
            id:    Math.floor(Math.random() * 10000),
            title,
            body,
            sound: 'default',
          }]
        })
      } catch (e) {}
    },

    // ── Native Camera for receipt scanning ────────────────────────────────
    async openNativeCamera(type = 'receipt') {
      if (!this.isNative || !Capacitor.Plugins.Camera) return
      const { Camera } = Capacitor.Plugins
      try {
        const photo = await Camera.getPhoto({
          quality:           90,
          allowEditing:      false,
          resultType:        'blob',
          source:            'CAMERA',
          saveToGallery:     false,
          correctOrientation: true,
        })
        // Convert to File object and call existing scanner
        const response = await fetch(photo.webPath)
        const blob     = await response.blob()
        const file     = new File([blob], 'photo.jpg', { type: 'image/jpeg' })
        const fakeEvent = { target: { files: [file] } }
        if (type === 'receipt') {
          await this.handleReceiptUpload(fakeEvent)
        } else {
          await this.handleInvoiceUpload(fakeEvent)
        }
      } catch (e) {
        if (e.message !== 'User cancelled photos app') {
          this.showToast('Camera error: ' + e.message)
        }
      }
    },

    // ── Biometric Login ────────────────────────────────────────────────────
    async biometricLogin() {
      if (!this.isNative || !this.biometricAvailable) return
      const { BiometricAuth } = Capacitor.Plugins
      try {
        await BiometricAuth.authenticate({
          reason:                 'Verify your identity to log in to Smart Riyal',
          cancelTitle:            'Cancel',
          allowDeviceCredential:  true,
        })
        // Biometric passed — restore saved credentials
        const savedToken  = localStorage.getItem('qb_token')
        const savedUserId = localStorage.getItem('qb_user_id')
        if (savedToken && savedUserId) {
          this.token  = savedToken
          this.userId = parseInt(savedUserId)
          this.showSetup = false
          await this.loadAll()
          await Promise.all([this.loadSubscription(), this.loadLottery(), this.loadLoans(), this.loadProjects(), this.loadUsageStats()])
          await this.startNativeSms()
          this.checkBiometricPostLogin()
          this.showToast('Welcome back! 🔐')
          this.page = 'dashboard'
        } else {
          this.showToast('No saved session — please log in first.')
        }
      } catch (e) {
        if (!e.message?.includes('cancel')) {
          this.showToast('Biometric auth failed: ' + e.message)
        }
      }
    },

    // ── Server URL config (for mobile pointing to remote server) ──────────
    saveServerUrl() {
      const url = (this.serverUrlInput || '').trim().replace(/\/$/, '')
      if (!url) return
      localStorage.setItem('qb_server', url)
      this.serverUrl = url
      this.showToast('Server URL saved — restart the app to apply')
    },

    // ══════════════════════════════════════════════════════════════════════
    // API HELPER
    // ══════════════════════════════════════════════════════════════════════

    async api(method, path, body = null) {
      const opts = { method, headers: { 'Content-Type': 'application/json' } }
      if (this.token) opts.headers['Authorization'] = `Bearer ${this.token}`
      if (body) opts.body = JSON.stringify(body)
      const res = await fetch(API + path, opts)
      if (!res.ok) {
        const err = await res.json().catch(() => ({ detail: 'Request failed' }))
        throw new Error(err.detail || 'Error')
      }
      return res.json()
    },

    // ══════════════════════════════════════════════════════════════════════
    // LOAD ALL DATA
    // ══════════════════════════════════════════════════════════════════════

    async loadAll() {
      this.loading = true
      try {
        const now = new Date()
        const [user, report, cats, exps] = await Promise.all([
          this.api('GET', `/users/${this.userId}`),
          this.api('GET', `/users/${this.userId}/report`),
          this.api('GET', '/categories'),
          this.api('GET', `/users/${this.userId}/expenses?month=${this.expenseMonth}&year=${this.expenseYear}`),
        ])
        this.user = user
        this.report = report
        this.categories = cats.categories
        this.expenses = exps
        this.lifestyleData = await this.api('GET', `/lifestyle-data/${user.lifestyle_type}`)
        // Sync settings forms
        this.settingsForm.notification_email = user.notification_email || ''
        this.settingsForm.email_alerts = user.email_alerts || 'false'
        this.settingsForm.phone = user.phone || ''
        this.profileForm = {
          salary: user.salary, rent: user.rent,
          goal_savings: user.goal_savings, lifestyle_type: user.lifestyle_type
        }
        this.$nextTick(() => this.renderAllCharts())
      } catch (e) {
        this.showToast('Failed to load: ' + e.message)
      } finally {
        this.loading = false
      }
    },

    async refreshReport() {
      this.report = await this.api('GET', `/users/${this.userId}/report`)
      this.$nextTick(() => this.renderAllCharts())
    },

    // ══════════════════════════════════════════════════════════════════════
    // SETUP
    // ══════════════════════════════════════════════════════════════════════

    async checkSalary() {
      if (!this.form.salary) return
      try {
        const data = await this.api('GET', `/salary-advice/${this.form.salary}`)
        this.salaryAdvice = `💡 Recommended: ${data.label} (${data.recommended_lifestyle})`
        this.form.lifestyle_type = data.recommended_lifestyle
      } catch {}
    },

    async createUser() {
      this.setupLoading = true
      this.setupError = ''
      try {
        const financials = {
          salary:        parseFloat(this.form.salary || 0),
          rent:          parseFloat(this.form.rent || 0),
          internet:      parseFloat(this.form.internet || 100),
          mobile:        parseFloat(this.form.mobile || 50),
          lifestyle_type: this.form.lifestyle_type || 'middle',
          goal_savings:  parseFloat(this.form.goal_savings || 0),
        }
        if (this.needsSetup) {
          // Google user completing financial setup
          await this.api('PUT', `/users/${this.userId}`, financials)
          this.needsSetup = false
        } else {
          // Email/password signup → /auth/register returns a JWT
          if (!this.form.password || this.form.password.length < 6) {
            this.setupError = 'Password must be at least 6 characters.'
            this.setupLoading = false
            return
          }
          const data = await this.api('POST', '/auth/register', {
            name: this.form.name, email: this.form.email,
            password: this.form.password, ...financials
          })
          localStorage.setItem('qb_token', data.token)
          localStorage.setItem('qb_user_id', data.user_id)
          this.token = data.token
          this.userId = data.user_id
        }
        await this.loadAll()
        await Promise.all([this.loadSubscription(), this.loadLottery(), this.loadUsageStats()])
        this.page = 'dashboard'
        const firstName = (this.googleUser?.name || this.form.name || 'friend').split(' ')[0]
        this.showToast(`Welcome, ${firstName}! 🎉`)
      } catch (e) {
        const msg = e.message || 'Setup failed. Try again.'
        // Auto-switch to login if email already registered
        if (msg.toLowerCase().includes('already registered') || msg.toLowerCase().includes('sign in instead')) {
          this.loginForm.email    = this.form.email
          this.loginForm.password = ''
          this.loginError = 'That email is already registered. Please sign in.'
          this.authMode   = 'login'
          this.setupLoading = false
          return
        }
        this.setupError = msg
      } finally {
        this.setupLoading = false
      }
    },

    async loginUser() {
      if (!this.loginForm.email || !this.loginForm.password) {
        this.loginError = 'Please enter your email and password.'
        return
      }
      this.loginLoading = true
      this.loginError = ''
      try {
        const data = await this.api('POST', '/auth/login', {
          email: this.loginForm.email,
          password: this.loginForm.password,
        })
        localStorage.setItem('qb_token', data.token)
        localStorage.setItem('qb_user_id', data.user_id)
        this.token  = data.token
        this.userId = data.user_id
        this.showSetup = false
        await this.loadAll()
        await Promise.all([this.loadSubscription(), this.loadLottery(), this.loadUsageStats()])
        this.page = 'dashboard'
        this.showToast(`Welcome back, ${data.user.name.split(' ')[0]}! 👋`)
        // Check biometrics AFTER login (avoids iOS permission dialogs at boot)
        this.checkBiometricPostLogin()
      } catch (e) {
        const msg = e.message || 'Login failed.'
        // Auto-switch to signup if no account found
        if (msg.toLowerCase().includes('no account found') || msg.toLowerCase().includes('please sign up')) {
          this.form.email    = this.loginForm.email
          this.form.password = ''
          this.setupError    = `No account found for ${this.loginForm.email}. Create one below.`
          this.authMode      = 'signup'
          this.setupStep     = 1
          this.loginLoading  = false
          return
        }
        // Google-only account — clear password, pulse the Google button
        if (msg.toLowerCase().includes('google sign-in') || msg.toLowerCase().includes('continue with google')) {
          this.loginForm.password = ''
          this.loginError = '↑ This account was created with Google. Use "Continue with Google" above.'
          this.googleHint = true
          setTimeout(() => { this.googleHint = false }, 2500)
          this.loginLoading = false
          return
        }
        this.loginError = msg
      } finally {
        this.loginLoading = false
      }
    },

    async sendForgotPassword() {
      if (!this.forgotEmail) {
        this.forgotMsg = 'Please enter your email address.'
        this.forgotSuccess = false
        return
      }
      this.forgotLoading = true
      this.forgotMsg = ''
      try {
        const data = await this.api('POST', '/auth/forgot-password', { email: this.forgotEmail })
        this.forgotMsg = data.message || 'Reset link sent! Check your inbox.'
        this.forgotSuccess = true
      } catch (e) {
        this.forgotMsg = e.message || 'Something went wrong. Please try again.'
        this.forgotSuccess = false
      } finally {
        this.forgotLoading = false
      }
    },

    async submitResetPassword() {
      if (!this.resetPassword || this.resetPassword.length < 6) {
        this.forgotMsg = 'Password must be at least 6 characters.'
        this.forgotSuccess = false
        return
      }
      this.forgotLoading = true
      this.forgotMsg = ''
      try {
        const data = await this.api('POST', '/auth/reset-password', {
          token: this.resetToken,
          new_password: this.resetPassword,
        })
        this.forgotMsg = data.message || 'Password updated! You can now sign in.'
        this.forgotSuccess = true
        // After 2s redirect to login
        setTimeout(() => {
          this.authMode = 'login'
          this.forgotMsg = ''
          this.resetToken = ''
          this.resetPassword = ''
          // Remove token from URL
          history.replaceState({}, '', window.location.pathname)
        }, 2000)
      } catch (e) {
        this.forgotMsg = e.message || 'Reset failed. The link may have expired.'
        this.forgotSuccess = false
      } finally {
        this.forgotLoading = false
      }
    },

    logout() {
      localStorage.removeItem('qb_user_id')
      localStorage.removeItem('qb_token')
      this.userId = null; this.token = null; this.user = null; this.report = null
      this.subscription = null; this.subscriptionLoaded = false
      this.lottery = null; this.lotteryTickets = null
      this.needsSetup = false; this.showSetup = false; this.googleUser = null
      this.authMode = 'signup'; this.loginForm = { email: '', password: '' }
      this.loginError = ''; this.setupError = ''
      this.expenses = []; this.setupStep = 1; this.chatMessages = []
      this.page = 'dashboard'
    },

    toggleDark() {
      this.dark = !this.dark
      document.documentElement.classList.toggle('dark', this.dark)
      localStorage.setItem('qb_dark', this.dark)
    },

    // ══════════════════════════════════════════════════════════════════════
    // GOOGLE AUTH & CONFIG
    // ══════════════════════════════════════════════════════════════════════

    async loadConfig() {
      try {
        const cfg = await this.api('GET', '/config')
        this.googleClientId = cfg.google_client_id || ''
        if (this.googleClientId) this.initGoogleAuth()
      } catch {}
    },

    initGoogleAuth() {
      const script = document.createElement('script')
      script.src = 'https://accounts.google.com/gsi/client'
      script.async = true
      script.onload = () => {
        try {
          google.accounts.id.initialize({
            client_id: this.googleClientId,
            callback: (resp) => this.loginWithGoogle(resp.credential),
          })
          // Render button on both login card and signup card
          ;['google-signin-btn', 'google-signin-btn-signup'].forEach(id => {
            const btn = document.getElementById(id)
            if (btn) {
              google.accounts.id.renderButton(btn, {
                type: 'standard', theme: 'outline', size: 'large',
                text: 'continue_with', width: btn.offsetWidth || 320,
              })
            }
          })
        } catch (e) { console.warn('GSI init:', e) }
      }
      document.head.appendChild(script)
    },

    async loginWithGoogle(credential) {
      this.googleHint = false
      this.loginError = ''
      this.setupLoading = true
      this.setupError = ''
      try {
        const data = await this.api('POST', '/auth/google', { id_token: credential })
        localStorage.setItem('qb_token', data.token)
        localStorage.setItem('qb_user_id', data.user_id)
        this.token = data.token
        this.userId = data.user_id
        this.googleUser = data.user

        if (data.is_new) {
          // New Google user — needs financial setup (steps 2-3)
          this.needsSetup = true
          this.form.name  = data.user.name
          this.form.email = data.user.email
          this.setupStep  = 2
        } else {
          // Returning user — straight to app
          this.needsSetup = false
          await this.loadAll()
          await Promise.all([this.loadSubscription(), this.loadLottery(), this.loadUsageStats()])
          this.page = 'dashboard'
          this.showToast(`Welcome back, ${data.user.name.split(' ')[0]}! 👋`)
        }
      } catch (e) {
        this.setupError = e.message
      } finally {
        this.setupLoading = false
      }
    },

    // ══════════════════════════════════════════════════════════════════════
    // SUBSCRIPTION
    // ══════════════════════════════════════════════════════════════════════

    async loadSubscription() {
      try {
        this.subscription = await this.api('GET', `/users/${this.userId}/subscription`)
      } catch {
        this.subscription = { is_subscribed: false, days_left: 0, expires: null }
      } finally {
        this.subscriptionLoaded = true
      }
    },

    // ── Pro / Free helpers ─────────────────────────────────────────────────

    isPro() {
      return !!(this.subscription?.is_subscribed)
    },

    handleNavClick(link) {
      if (link.pro && !this.isPro()) {
        this.upgradeModalFor = link.label.replace(' 🎰','')
        this.upgradeModalMsg  = `${link.label.replace(' 🎰','')} is a Pro-only feature. Upgrade to Smart Riyal Pro to unlock it.`
        this.showUpgradeModal = true
        this.sidebarOpen = false
        return
      }
      this.page = link.id
      this.sidebarOpen = false
      if (link.id === 'loans')    this.loadLoans()
      if (link.id === 'projects') this.loadProjects()
    },

    async loadUsageStats() {
      if (!this.userId) return
      try {
        this.usageStats = await this.api('GET', `/users/${this.userId}/usage`)
      } catch {
        this.usageStats = null
      }
    },

    chatLimitLabel() {
      if (!this.usageStats) return ''
      const { used, limit } = this.usageStats.chat
      if (limit === -1) return ''
      return `${used}/${limit} messages today`
    },

    chatLimitHit() {
      if (!this.usageStats) return false
      const { used, limit } = this.usageStats.chat
      if (limit === -1) return false
      return used >= limit
    },

    // ── Subscription ───────────────────────────────────────────────────────

    async subscribe(months) {
      months = parseInt(months) || 1
      this.subscribeLoading = true
      this.subscribeError = ''
      try {
        await this.api('POST', `/users/${this.userId}/subscribe`, { method: 'card', months })
        this.showToast(`🎉 Subscribed for ${months} month(s)! Thank you!`)
        await this.loadSubscription()
        if (this.subscription?.is_subscribed) this.page = 'dashboard'
      } catch (e) {
        this.subscribeError = e.message
      } finally {
        this.subscribeLoading = false
      }
    },

    // ══════════════════════════════════════════════════════════════════════
    // LOTTERY
    // ══════════════════════════════════════════════════════════════════════

    async loadLottery() {
      try {
        const [draw, tickets] = await Promise.all([
          this.api('GET', '/lottery'),
          this.api('GET', `/users/${this.userId}/lottery/tickets`),
        ])
        this.lottery       = draw
        this.lotteryTickets = tickets
      } catch {}
    },

    async buyTickets() {
      const qty = parseInt(this.lotteryQty) || 1
      if (qty < 1 || qty > 100) { this.showToast('Enter 1–100 tickets'); return }
      this.lotteryLoading = true
      try {
        const result = await this.api('POST', `/users/${this.userId}/lottery/buy`, {
          draw_id: this.lottery.id, quantity: qty,
        })
        const nums = result.tickets.slice(0, 5).join(', ') + (result.tickets.length > 5 ? '…' : '')
        this.showToast(`🎟️ ${qty} ticket(s)! Numbers: ${nums}`)
        await this.loadLottery()
        this.lotteryQty = 1
      } catch (e) {
        this.showToast('Failed: ' + e.message)
      } finally {
        this.lotteryLoading = false
      }
    },

    // ══════════════════════════════════════════════════════════════════════
    // LOANS
    // ══════════════════════════════════════════════════════════════════════

    async loadLoans() {
      try {
        this.loans = await this.api('GET', `/users/${this.userId}/loans`)
      } catch {}
    },

    loansGiven()  { return this.loans.filter(l => l.loan_type === 'given') },
    loansTaken()  { return this.loans.filter(l => l.loan_type === 'taken') },
    totalGiven()  { return this.loans.filter(l => l.loan_type === 'given' && l.status !== 'paid').reduce((s, l) => s + l.remaining, 0) },
    totalTaken()  { return this.loans.filter(l => l.loan_type === 'taken' && l.status !== 'paid').reduce((s, l) => s + l.remaining, 0) },

    loanIsOverdue(loan) {
      if (!loan.due_date || loan.status === 'paid') return false
      return new Date(loan.due_date) < new Date()
    },

    openAddLoan(type) {
      this.loanForm = { loan_type: type, person_name: '', amount: '', description: '', due_date: '' }
      this.loanEditId = null
      this.showLoanForm = true
    },

    openEditLoan(loan) {
      this.loanEditId = loan.id
      this.loanForm = {
        loan_type:   loan.loan_type,
        person_name: loan.person_name,
        amount:      loan.amount,
        description: loan.description || '',
        due_date:    loan.due_date ? loan.due_date.split('T')[0] : '',
      }
      this.showLoanForm = true
    },

    async saveLoan() {
      if (!this.loanForm.person_name || !this.loanForm.amount) {
        this.showToast('Enter person name and amount'); return
      }
      try {
        const payload = {
          loan_type:   this.loanForm.loan_type,
          person_name: this.loanForm.person_name.trim(),
          amount:      parseFloat(this.loanForm.amount),
          description: this.loanForm.description || '',
          due_date:    this.loanForm.due_date || null,
        }
        if (this.loanEditId) {
          // editing existing — include payment info unchanged
          const existing = this.loans.find(l => l.id === this.loanEditId)
          payload.amount_paid = existing ? existing.amount_paid : 0
          payload.status      = existing ? existing.status      : 'pending'
          await this.api('PUT', `/users/${this.userId}/loans/${this.loanEditId}`, payload)
          this.showToast('✏️ Loan updated')
        } else {
          await this.api('POST', `/users/${this.userId}/loans`, payload)
          this.showToast(payload.loan_type === 'given' ? '💸 Loan given recorded' : '📥 Loan taken recorded')
        }
        this.showLoanForm = false
        this.loanEditId = null
        await this.loadLoans()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    openMarkPaid(loan) {
      this.loanPayForm = { loan_id: loan.id, amount_paid: loan.amount, note: '', status: 'paid' }
      this.showLoanPayModal = true
    },

    openPartialPay(loan) {
      this.loanPayForm = { loan_id: loan.id, amount_paid: loan.amount_paid || 0, note: '', status: 'partial' }
      this.showLoanPayModal = true
    },

    async saveLoanPayment() {
      const paid = parseFloat(this.loanPayForm.amount_paid) || 0
      const loan = this.loans.find(l => l.id === this.loanPayForm.loan_id)
      if (!loan) return
      const status = paid >= loan.amount ? 'paid' : paid > 0 ? 'partial' : 'pending'
      try {
        await this.api('PATCH', `/users/${this.userId}/loans/${loan.id}`, {
          amount_paid: paid, status, note: this.loanPayForm.note || '',
          description: loan.description, due_date: loan.due_date || null,
        })
        this.showLoanPayModal = false
        this.showToast(status === 'paid' ? '✅ Loan fully settled!' : '📝 Payment recorded')
        await this.loadLoans()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    async deleteLoan(id) {
      if (!confirm('Delete this loan record?')) return
      try {
        await this.api('DELETE', `/users/${this.userId}/loans/${id}`)
        this.showToast('Loan deleted')
        await this.loadLoans()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    openLoanSpend(loan) {
      this.loanSpendForm = { loan_id: loan.id, amount: '', note: '' }
      this.showLoanSpendModal = true
    },

    async saveLoanSpend() {
      const amt = parseFloat(this.loanSpendForm.amount)
      if (!amt || amt <= 0) { this.showToast('Enter a valid amount'); return }
      try {
        await this.api('POST', `/users/${this.userId}/loans/${this.loanSpendForm.loan_id}/spend`, {
          amount: amt, note: this.loanSpendForm.note || ''
        })
        this.showLoanSpendModal = false
        this.showToast('💸 Spending recorded!')
        await this.loadLoans()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    // ══════════════════════════════════════════════════════════════════════
    // PROJECTS
    // ══════════════════════════════════════════════════════════════════════

    async loadProjects() {
      try { this.projects = await this.api('GET', `/users/${this.userId}/projects`) } catch {}
    },

    projectsActive()    { return this.projects.filter(p => p.status === 'active') },
    projectsCompleted() { return this.projects.filter(p => p.status === 'completed') },
    totalEarned()       { return this.projects.reduce((s, p) => s + (p.amount_received || 0), 0) },
    totalPending()      { return this.projects.filter(p => p.status !== 'cancelled').reduce((s, p) => s + (p.pending || 0), 0) },

    openAddProject() {
      this.projectEditId = null
      this.projectForm = { project_name: '', client_name: '', description: '', contract_amount: '', start_date: '', deadline: '' }
      this.showProjectForm = true
    },

    openEditProject(proj) {
      this.projectEditId = proj.id
      this.projectForm = {
        project_name:    proj.project_name,
        client_name:     proj.client_name || '',
        description:     proj.description || '',
        contract_amount: proj.contract_amount || '',
        start_date:      proj.start_date ? proj.start_date.split('T')[0] : '',
        deadline:        proj.deadline   ? proj.deadline.split('T')[0]   : '',
      }
      this.showProjectForm = true
    },

    async saveProject() {
      if (!this.projectForm.project_name) { this.showToast('Enter a project name'); return }
      try {
        const payload = {
          project_name:    this.projectForm.project_name.trim(),
          client_name:     this.projectForm.client_name.trim(),
          description:     this.projectForm.description.trim(),
          contract_amount: parseFloat(this.projectForm.contract_amount) || 0,
          start_date:      this.projectForm.start_date || null,
          deadline:        this.projectForm.deadline   || null,
        }
        if (this.projectEditId) {
          const existing = this.projects.find(p => p.id === this.projectEditId)
          payload.amount_received = existing ? existing.amount_received : 0
          payload.status          = existing ? existing.status          : 'active'
          await this.api('PUT', `/users/${this.userId}/projects/${this.projectEditId}`, payload)
          this.showToast('✏️ Project updated')
        } else {
          await this.api('POST', `/users/${this.userId}/projects`, payload)
          this.showToast('🚀 Project added!')
        }
        this.showProjectForm = false
        this.projectEditId = null
        await this.loadProjects()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    openAddPayment(proj) {
      this.projectPayForm = { project_id: proj.id, amount: '', note: '' }
      this.showProjectPayModal = true
    },

    async saveProjectPayment() {
      const amt = parseFloat(this.projectPayForm.amount)
      if (!amt || amt <= 0) { this.showToast('Enter a valid amount'); return }
      try {
        await this.api('PATCH', `/users/${this.userId}/projects/${this.projectPayForm.project_id}/payment`, {
          amount: amt, note: this.projectPayForm.note || ''
        })
        this.showProjectPayModal = false
        this.showToast('💰 Payment recorded!')
        await this.loadProjects()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    async markProjectComplete(proj) {
      try {
        await this.api('PUT', `/users/${this.userId}/projects/${proj.id}`, {
          project_name: proj.project_name, client_name: proj.client_name,
          description: proj.description, contract_amount: proj.contract_amount,
          amount_received: proj.amount_received, status: 'completed',
          start_date: proj.start_date ? proj.start_date.split('T')[0] : null,
          deadline:   proj.deadline   ? proj.deadline.split('T')[0]   : null,
        })
        this.showToast('✅ Project marked complete')
        await this.loadProjects()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    async deleteProject(id) {
      if (!confirm('Delete this project?')) return
      try {
        await this.api('DELETE', `/users/${this.userId}/projects/${id}`)
        this.showToast('Project deleted')
        await this.loadProjects()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    openProjExpense(proj) {
      this.projExpenseForm = { project_id: proj.id, amount: '', note: '' }
      this.showProjExpenseModal = true
    },

    async saveProjExpense() {
      const amt = parseFloat(this.projExpenseForm.amount)
      if (!amt || amt <= 0) { this.showToast('Enter a valid amount'); return }
      try {
        await this.api('POST', `/users/${this.userId}/projects/${this.projExpenseForm.project_id}/expense`, {
          amount: amt, note: this.projExpenseForm.note || ''
        })
        this.showProjExpenseModal = false
        this.showToast('🧾 Project expense logged!')
        await this.loadProjects()
      } catch (e) { this.showToast('Error: ' + e.message) }
    },

    // ══════════════════════════════════════════════════════════════════════
    // LOCATION DEALS
    // ══════════════════════════════════════════════════════════════════════

    async loadAreas() {
      try {
        const data = await this.api('GET', '/areas')
        this.areas = data.areas
      } catch {}
    },

    getLocationDeals() {
      this.locationOpen = true
      this.locationError = ''
      this.locationDeals = null

      if (!navigator.geolocation) {
        this.locationError = 'no_geo'
        return
      }
      this.locationLoading = true
      navigator.geolocation.getCurrentPosition(
        async (pos) => {
          try {
            const { latitude: lat, longitude: lng } = pos.coords
            const data = await this.api('GET', `/location-deals?lat=${lat}&lng=${lng}`)
            this.locationDeals = data
          } catch (e) {
            this.locationError = e.message
          } finally {
            this.locationLoading = false
          }
        },
        (err) => {
          this.locationLoading = false
          // code 1 = denied, code 2 = unavailable, code 3 = timeout
          this.locationError = err.code === 1 ? 'denied' : 'unavailable'
        },
        { timeout: 10000, maximumAge: 300000 }
      )
    },

    async selectArea(areaId) {
      if (!areaId) return
      this.locationLoading = true
      this.locationError = ''
      this.locationDeals = null
      try {
        const data = await this.api('GET', `/location-deals/area/${areaId}`)
        this.locationDeals = data
      } catch (e) {
        this.locationError = e.message
      } finally {
        this.locationLoading = false
      }
    },

    // ══════════════════════════════════════════════════════════════════════
    // EXPENSES
    // ══════════════════════════════════════════════════════════════════════

    async loadExpenses() {
      this.expensesLoading = true
      try {
        this.expenses = await this.api('GET',
          `/users/${this.userId}/expenses?month=${this.expenseMonth}&year=${this.expenseYear}`)
      } catch(e) { this.showToast('Failed to load expenses') }
      finally { this.expensesLoading = false }
    },

    prevExpenseMonth() {
      if (this.expenseMonth === 1) { this.expenseMonth = 12; this.expenseYear-- }
      else { this.expenseMonth-- }
      this.loadExpenses()
    },

    nextExpenseMonth() {
      const now = new Date()
      if (this.expenseYear === now.getFullYear() && this.expenseMonth === now.getMonth() + 1) return
      if (this.expenseMonth === 12) { this.expenseMonth = 1; this.expenseYear++ }
      else { this.expenseMonth++ }
      this.loadExpenses()
    },

    expenseMonthLabel() {
      return new Date(this.expenseYear, this.expenseMonth - 1, 1)
        .toLocaleDateString('en-GB', { month: 'long', year: 'numeric' })
    },

    isCurrentExpenseMonth() {
      const now = new Date()
      return this.expenseMonth === now.getMonth() + 1 && this.expenseYear === now.getFullYear()
    },

    async addExpense() {
      if (!this.expenseForm.amount || parseFloat(this.expenseForm.amount) <= 0) {
        this.showToast('Enter a valid amount'); return
      }
      if (this.expenseForm.category === 'Other' && !this.expenseForm.description.trim()) {
        this.showToast('Please tell us what you bought'); return
      }
      try {
        const exp = await this.api('POST', `/users/${this.userId}/expenses`, {
          category: this.expenseForm.category,
          description: this.expenseForm.description,
          amount: parseFloat(this.expenseForm.amount),
        })
        if (this.isCurrentExpenseMonth()) this.expenses.unshift(exp)
        this.expenseForm = { category: 'Breakfast', description: '', amount: '' }
        this.showExpenseForm = false
        this.showToast('Expense added ✓')
        await this.refreshReport()
      } catch (e) { this.showToast('Failed: ' + e.message) }
    },

    async quickAdd(item) {
      try {
        const exp = await this.api('POST', `/users/${this.userId}/expenses`, {
          category: item.category, description: item.label, amount: item.amount,
        })
        if (this.isCurrentExpenseMonth()) this.expenses.unshift(exp)
        this.showToast(`${item.label} — ${item.amount} QAR ✓`)
        await this.refreshReport()
      } catch (e) { this.showToast('Failed: ' + e.message) }
    },

    async deleteExpense(id) {
      try {
        await this.api('DELETE', `/expenses/${id}`)
        this.expenses = this.expenses.filter(e => e.id !== id)
        this.showToast('Removed')
        await this.refreshReport()
      } catch (e) { this.showToast('Failed: ' + e.message) }
    },

    // ══════════════════════════════════════════════════════════════════════
    // AI CHAT
    // ══════════════════════════════════════════════════════════════════════

    async sendChatMessage() {
      const text = this.chatInput.trim()
      if (!text || this.chatLoading) return

      // Check client-side limit before sending
      if (this.chatLimitHit()) {
        this.upgradeModalFor = 'AI Chat'
        this.upgradeModalMsg  = `You've used all ${this.usageStats.chat.limit} daily AI messages (free plan). Upgrade to Pro for 300 messages/day.`
        this.showUpgradeModal = true
        return
      }

      this.chatMessages.push({ role: 'user', content: text })
      this.chatInput = ''
      this.chatLoading = true
      this.$nextTick(() => this.scrollChat())
      try {
        const data = await this.api('POST', `/users/${this.userId}/chat`, {
          messages: this.chatMessages.map(m => ({ role: m.role, content: m.content }))
        })
        this.chatMessages.push({ role: 'assistant', content: data.reply })
        // Refresh usage stats after successful message
        await this.loadUsageStats()
      } catch (e) {
        const msg = e.message || ''
        if (msg.includes('limit reached') || msg.includes('Upgrade')) {
          // Server-side limit hit — show upgrade modal
          this.chatMessages.pop() // remove the user message we just added
          this.upgradeModalFor = 'AI Chat'
          this.upgradeModalMsg  = msg
          this.showUpgradeModal = true
          await this.loadUsageStats()
        } else {
          this.chatMessages.push({ role: 'assistant', content: '⚠️ ' + msg })
        }
      } finally {
        this.chatLoading = false
        this.$nextTick(() => this.scrollChat())
      }
    },

    sendQuickQuestion(q) {
      this.chatInput = q
      this.sendChatMessage()
    },

    scrollChat() {
      const box = document.getElementById('chatBox')
      if (box) box.scrollTop = box.scrollHeight
    },

    // ── Chat message formatter ─────────────────────────────────────────────
    formatChatMsg(text) {
      try {
        if (!text) return ''
        // Strip any leftover markdown bold/italic
        text = String(text)
          .replace(/\*\*(.+?)\*\*/g, '$1')
          .replace(/\*(.+?)\*/g, '$1')

        // Safe HTML escape
        const esc = (s) => String(s)
          .replace(/&/g, '&amp;')
          .replace(/</g, '&lt;')
          .replace(/>/g, '&gt;')
          .replace(/"/g, '&quot;')

        // Known section-heading emoji prefixes the backend uses
        const SECTION_EMOJI = [
          '\uD83D\uDCCA', // 📊
          '\uD83D\uDCB0', // 💰
          '\uD83D\uDCBC', // 💼
          '\uD83D\uDCC5', // 📅
          '\uD83C\uDFC5', // 🏅
          '\uD83D\uDCC6', // 📆
          '\uD83E\uDD1D', // 🤝
          '\uD83D\uDCC1', // 📁
          '\uD83E\uDD16', // 🤖
          '\u2705',       // ✅
          '\uD83D\uDCB8', // 💸
          '\uD83D\uDCB3', // 💳
        ]

        const lines = text.split('\n')
        let html = '', inList = false

        const closeList = () => {
          if (inList) { html += '</ul>'; inList = false }
        }

        for (let i = 0; i < lines.length; i++) {
          const line = lines[i].trimEnd()
          const trimmed = line.trim()

          // Blank line
          if (!trimmed) {
            closeList()
            html += '<div style="height:5px"></div>'
            continue
          }

          // 💡 Tip line
          if (trimmed.startsWith('\uD83D\uDCA1')) {
            closeList()
            const tip = esc(trimmed.replace(/^\uD83D\uDCA1\s*(Tip:?\s*)?/i, ''))
            html += `<div class="msg-tip">\uD83D\uDCA1 ${tip}</div>`
            continue
          }

          // ⚠ Warning line
          if (trimmed.startsWith('\u26A0') || trimmed.startsWith('\u274C')) {
            closeList()
            html += `<div class="msg-warn">${esc(trimmed)}</div>`
            continue
          }

          // Offline/muted note (starts and ends with parenthesis)
          if (trimmed.startsWith('(') && trimmed.endsWith(')')) {
            closeList()
            html += `<div class="msg-muted">${esc(trimmed)}</div>`
            continue
          }

          // Bullet line — starts with • or -
          if (/^[•\-]\s/.test(trimmed)) {
            if (!inList) { html += '<ul>'; inList = true }
            html += `<li>${esc(trimmed.replace(/^[•\-]\s*/, ''))}</li>`
            continue
          }

          // Section heading — starts with a known section emoji
          const isSection = SECTION_EMOJI.some(e => trimmed.startsWith(e))
          if (isSection) {
            closeList()
            html += `<span class="msg-section-title">${esc(trimmed)}</span>`
            continue
          }

          // Regular body text
          closeList()
          html += `<div class="msg-body">${esc(trimmed)}</div>`
        }

        closeList()
        return html

      } catch (e) {
        // Fallback: plain escaped text if formatter errors
        return String(text || '')
          .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
          .replace(/\n/g, '<br>')
      }
    },

    // ══════════════════════════════════════════════════════════════════════
    // RECEIPT SCANNER
    // ══════════════════════════════════════════════════════════════════════

    async handleReceiptUpload(event) {
      const file = event.target.files[0]
      event.target.value = ''          // reset so same file can be re-uploaded
      if (!file) return
      this.scanLoading = true
      this.scanResult = null
      try {
        const formData = new FormData()
        formData.append('file', file)
        const res = await fetch(`${API}/users/${this.userId}/scan-receipt`, {
          method: 'POST', body: formData
        })
        this.scanResult = await res.json()
        if (!this.scanResult.error) {
          this.scanExpense = {
            amount: this.scanResult.total || '',
            category: this.scanResult.category || 'Food & Groceries',
            description: this.scanResult.store_name || this.scanResult.description || '',
          }
        }
      } catch (e) {
        this.scanResult = { error: 'Upload failed: ' + e.message }
      } finally {
        this.scanLoading = false
      }
    },

    async handleInvoiceUpload(event) {
      const file = event.target.files[0]
      event.target.value = ''          // reset so same file can be re-uploaded
      if (!file) return
      this.scanLoading = true
      this.scanResult = null
      try {
        const formData = new FormData()
        formData.append('file', file)
        const res = await fetch(`${API}/users/${this.userId}/scan-invoice`, {
          method: 'POST', body: formData,
          headers: this.token ? { 'Authorization': `Bearer ${this.token}` } : {},
        })
        this.scanResult = await res.json()
        if (!this.scanResult.error) {
          // Convert foreign currency to QAR if needed
          let amountQAR = parseFloat(this.scanResult.total) || 0
          const currency = (this.scanResult.currency || 'QAR').toUpperCase()
          if (currency !== 'QAR' && amountQAR > 0) {
            try {
              const fx = await this.api('GET', `/convert?amount=${amountQAR}&to=${currency}`)
              // fx gives QAR → currency rate; we need currency → QAR
              if (fx && fx.rate) amountQAR = Math.round((amountQAR / fx.rate) * 100) / 100
            } catch {}
          }
          this.scanExpense = {
            amount: amountQAR,
            category: this.scanResult.category || 'Software & Subscriptions',
            description: [this.scanResult.vendor, this.scanResult.description].filter(Boolean).join(' — '),
          }
        }
      } catch (e) {
        this.scanResult = { error: 'Upload failed: ' + e.message }
      } finally {
        this.scanLoading = false
      }
    },

    async confirmScannedExpense() {
      if (!this.scanExpense.amount) { this.showToast('Enter an amount'); return }
      try {
        const exp = await this.api('POST', `/users/${this.userId}/expenses`, {
          category: this.scanExpense.category,
          description: this.scanExpense.description,
          amount: parseFloat(this.scanExpense.amount),
        })
        this.expenses.unshift(exp)
        this.scannerOpen = false
        this.scanResult = null
        this.scanExpense = {}
        const label = this.scanMode === 'invoice' ? 'Invoice imported ✓' : 'Receipt expense added ✓'
        this.showToast(label)
        await this.refreshReport()
      } catch (e) { this.showToast('Failed: ' + e.message) }
    },

    // ══════════════════════════════════════════════════════════════════════
    // CURRENCY
    // ══════════════════════════════════════════════════════════════════════

    async loadCurrencies() {
      try {
        const data = await this.api('GET', '/currencies')
        this.currencies = data.currencies
        await this.ensureRates()
      } catch {}
    },

    saveCurrency() {
      localStorage.setItem('qb_currency', this.selectedCurrency)
      this.showToast(`Currency: ${this.selectedCurrency}`)
    },

    async ensureRates() {
      if (Object.keys(this.rateCache).length > 1) return
      try {
        const important = ['USD', 'EUR', 'GBP', 'AED', 'SAR', 'INR', 'PKR', 'PHP']
        const newCache = { QAR: 1 }
        await Promise.all(important.map(async (code) => {
          try {
            const r = await fetch(`${API}/convert?amount=1&to=${code}`)
            const d = await r.json()
            newCache[code] = d.rate || 1
          } catch {}
        }))
        const fallback = { KWD:0.0844, BHD:0.1034, OMR:0.1056, BDT:30.20, NPR:36.50, EGP:13.25, JOD:0.1947, LKR:82.50, GHS:3.35 }
        Object.assign(newCache, fallback)
        this.rateCache = newCache
      } catch {}
    },

    // ══════════════════════════════════════════════════════════════════════
    // BUDGET (switch lifestyle)
    // ══════════════════════════════════════════════════════════════════════

    async switchLifestyle(type) {
      if (this.user?.lifestyle_type === type) return
      try {
        this.user = await this.api('PUT', `/users/${this.userId}`, { lifestyle_type: type })
        this.lifestyleData = await this.api('GET', `/lifestyle-data/${type}`)
        await this.refreshReport()
        this.showToast(`Switched to ${type} lifestyle ✓`)
      } catch (e) { this.showToast('Failed: ' + e.message) }
    },

    // ══════════════════════════════════════════════════════════════════════
    // SETTINGS
    // ══════════════════════════════════════════════════════════════════════

    async saveSettings() {
      this.settingsMsg = ''
      try {
        this.user = await this.api('PUT', `/users/${this.userId}`, {
          notification_email: this.settingsForm.notification_email,
          email_alerts: this.settingsForm.email_alerts,
        })
        this.settingsMsg = '✅ Settings saved'
        this.showToast('Settings saved ✓')
      } catch (e) { this.settingsMsg = '❌ ' + e.message }
    },

    async saveSettingsWithPhone() {
      this.settingsMsg = ''
      try {
        // Save phone number to profile
        this.user = await this.api('PUT', `/users/${this.userId}`, {
          notification_email: this.settingsForm.notification_email,
          email_alerts:       this.settingsForm.email_alerts,
          phone:              this.settingsForm.phone,
        })
        // Fetch / generate the SMS key
        const keyData = await this.api('GET', `/users/${this.userId}/sms-key`)
        this.user = { ...this.user, sms_key: keyData.sms_key }
        this.settingsMsg = '✅ Phone saved & SMS key ready!'
        this.showToast('Auto-tracking activated 📱')
      } catch (e) { this.settingsMsg = '❌ ' + e.message }
    },

    async testSmsEntry() {
      if (!this.testSmsText.trim()) return
      this.smsTestResult = null
      try {
        const res = await this.api('POST', `/users/${this.userId}/sms/parse`, {
          sms_text: this.testSmsText,
        })
        this.smsTestResult = {
          success: true,
          message: `✅ Created: ${res.parsed.amount} QAR — ${res.parsed.merchant} (${res.parsed.category})`,
        }
        await this.loadAll()  // refresh expenses list
        this.showToast(`📱 Auto-entry: ${res.parsed.amount} QAR at ${res.parsed.merchant}`)
      } catch (e) {
        this.smsTestResult = { success: false, message: '❌ ' + e.message }
      }
    },

    copyToClipboard(text, toastMsg = 'Copied!') {
      navigator.clipboard.writeText(text).then(() => this.showToast(toastMsg))
        .catch(() => {
          // Fallback for older browsers
          const el = document.createElement('textarea')
          el.value = text
          document.body.appendChild(el)
          el.select()
          document.execCommand('copy')
          document.body.removeChild(el)
          this.showToast(toastMsg)
        })
    },

    async saveProfile() {
      this.profileMsg = ''
      try {
        this.user = await this.api('PUT', `/users/${this.userId}`, {
          salary: parseFloat(this.profileForm.salary),
          rent: parseFloat(this.profileForm.rent),
          goal_savings: parseFloat(this.profileForm.goal_savings),
          lifestyle_type: this.profileForm.lifestyle_type,
        })
        await this.loadAll()
        this.profileMsg = '✅ Profile updated'
        this.showToast('Profile updated ✓')
      } catch (e) { this.profileMsg = '❌ ' + e.message }
    },

    async sendTestEmail() {
      try {
        const result = await this.api('POST', `/users/${this.userId}/notify`, { type: 'report', message: '' })
        if (result.success) {
          this.settingsMsg = `✅ Report sent to ${this.settingsForm.notification_email}`
          this.showToast('Email sent! ✓')
        } else {
          this.settingsMsg = '❌ ' + (result.error || 'Failed')
        }
      } catch (e) { this.settingsMsg = '❌ ' + e.message }
    },

    // ══════════════════════════════════════════════════════════════════════
    // CHARTS
    // ══════════════════════════════════════════════════════════════════════

    renderAllCharts() {
      this.renderDoughnut()
      this.renderBudgetBars()
      this.renderReportCharts()
      if (this.page === 'ai') this.renderScoreChart()
      this.ensureRates()
    },

    renderDoughnut() {
      const canvas = document.getElementById('doughnutChart')
      if (!canvas || !this.report) return
      const cats = this.report.monthly_summary?.by_category || {}
      const entries = Object.entries(cats).filter(([, v]) => v > 0)
      if (!entries.length) return
      if (this._charts.doughnut) this._charts.doughnut.destroy()
      const textColor = this._gc('--text-2')
      const surfaceColor = this._gc('--surface')
      this._charts.doughnut = new Chart(canvas, {
        type: 'doughnut',
        data: {
          labels: entries.map(([k]) => k.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase())),
          datasets: [{
            data: entries.map(([, v]) => Math.round(v)),
            backgroundColor: ['#8D1B3D','#C9A227','#2563eb','#16a34a','#9333ea','#ea580c','#0891b2','#64748b'],
            borderWidth: 2, borderColor: surfaceColor,
          }]
        },
        options: {
          responsive: true, cutout: '60%',
          plugins: {
            legend: { position: 'right', labels: { boxWidth: 12, font: { size: 11 }, color: textColor } },
            tooltip: { callbacks: { label: (c) => ` ${c.label}: ${c.raw.toLocaleString()} QAR` } }
          }
        }
      })
    },

    renderBudgetBars() {
      const container = document.getElementById('budgetBars')
      if (!container || !this.report) return
      const plan = this.report.monthly_summary?.budget_plan || {}
      const actual = this.report.monthly_summary?.by_category || {}
      const icons = { food:'🍽️', transport:'🚇', gym:'🏋️', clothing:'👕', entertainment:'🎬', savings:'💰', emergency:'🆘', other:'📦' }
      container.innerHTML = Object.entries(plan).slice(0, 7).map(([cat, planned]) => {
        const spent = actual[cat] || 0
        const pct = Math.min((spent / Math.max(planned, 1)) * 100, 100)
        const over = spent > planned
        return `<div>
          <div class="flex justify-between text-xs mb-1">
            <span style="color:var(--text-2)" class="capitalize">${icons[cat]||'📦'} ${cat}</span>
            <span class="font-medium" style="color:${over?'#ef4444':'var(--text)'}">${this.fmtC(spent)} / ${this.fmtC(planned)}</span>
          </div>
          <div class="h-2 rounded-full overflow-hidden" style="background:var(--surface-3)">
            <div class="h-full rounded-full transition-all" style="width:${pct}%;background:${over?'#ef4444':'#8D1B3D'}"></div>
          </div>
        </div>`
      }).join('')
    },

    renderReportCharts() {
      this.renderReportCatBars()
      this.renderBarChart()
      this.renderIncomeChart()
    },

    renderReportCatBars() {
      const container = document.getElementById('reportCatBars')
      if (!container || !this.report) return
      const cats = this.report.monthly_summary?.by_category || {}
      const plan = this.report.monthly_summary?.budget_plan || {}
      const total = this.report.monthly_summary?.total_spent || 1
      const COLORS_MAP = { food:'#8D1B3D', transport:'#2563eb', gym:'#16a34a', clothing:'#9333ea', entertainment:'#ea580c', savings:'#0891b2', other:'#64748b' }
      const entries = Object.entries(cats).filter(([,v])=>v>0).sort((a,b)=>b[1]-a[1])
      if (!entries.length) { container.innerHTML = ''; return }
      container.innerHTML = entries.map(([cat, val]) => {
        const pct = Math.round((val/total)*100)
        const budget = plan[cat]||0
        const over = budget > 0 && val > budget
        const color = COLORS_MAP[cat]||'#64748b'
        const label = cat.replace(/_/g,' ').replace(/\b\w/g,c=>c.toUpperCase())
        return `<div>
          <div class="flex justify-between text-sm mb-1">
            <span class="font-medium" style="color:var(--text)">${label}</span>
            <div class="flex items-center gap-2">
              <span class="text-xs" style="color:var(--text-3)">${pct}%</span>
              <span class="font-bold" style="color:var(--text)">${this.fmtC(val)}</span>
              ${budget>0?`<span class="text-xs px-1.5 py-0.5 rounded-full" style="${over?'background:rgba(239,68,68,0.1);color:#ef4444':'background:rgba(22,163,74,0.1);color:#16a34a'}">${over?'▲ over':'✓ ok'}</span>`:''}
            </div>
          </div>
          <div class="h-2.5 rounded-full overflow-hidden" style="background:var(--surface-3)">
            <div class="h-full rounded-full" style="width:${pct}%;background:${color}"></div>
          </div>
        </div>`
      }).join('')
    },

    renderBarChart() {
      const canvas = document.getElementById('barChart')
      if (!canvas || !this.report) return
      const cats = this.report.monthly_summary?.by_category || {}
      const plan = this.report.monthly_summary?.budget_plan || {}
      const labels = Object.keys(cats).map(k=>k.replace(/\b\w/g,c=>c.toUpperCase()))
      const actual = Object.values(cats).map(v=>Math.round(v))
      const budget = Object.keys(cats).map(k=>Math.round(plan[k]||0))
      if (this._charts.bar) this._charts.bar.destroy()
      const barTextColor = this._gc('--text-2')
      const barGridColor = this._gc('--border')
      this._charts.bar = new Chart(canvas, {
        type: 'bar',
        data: {
          labels,
          datasets: [
            { label: 'Actual', data: actual, backgroundColor: '#8D1B3D', borderRadius: 6 },
            { label: 'Budget', data: budget, backgroundColor: '#C9A227', borderRadius: 6 },
          ]
        },
        options: {
          responsive: true,
          plugins: {
            legend: { position:'top', labels: { color: barTextColor } },
            tooltip: { callbacks: { label: (c) => ` ${c.dataset.label}: ${this.fmtC(c.raw)}` } }
          },
          scales: {
            y: { ticks: { color: barTextColor, callback: (v) => v.toLocaleString() }, grid: { color: barGridColor } },
            x: { ticks: { color: barTextColor }, grid: { color: barGridColor } }
          }
        }
      })
    },

    renderIncomeChart() {
      const canvas = document.getElementById('incomeChart')
      if (!canvas || !this.report) return
      const s = this.report.monthly_summary
      const data = [
        { label: 'Fixed Costs', value: s.fixed_expenses, color: '#ef4444' },
        { label: 'Variable Spent', value: s.total_spent, color: '#f97316' },
        { label: 'Saved', value: Math.max(0, s.total_savings), color: '#16a34a' },
      ]
      if (this._charts.income) this._charts.income.destroy()
      const incTextColor = this._gc('--text-2')
      const incGridColor = this._gc('--border')
      this._charts.income = new Chart(canvas, {
        type: 'bar',
        data: {
          labels: data.map(d=>d.label),
          datasets: [{ data: data.map(d=>Math.round(d.value)), backgroundColor: data.map(d=>d.color), borderRadius: 8 }]
        },
        options: {
          responsive: true, indexAxis: 'y',
          plugins: { legend: { display: false }, tooltip: { callbacks: { label: (c) => ` ${c.raw.toLocaleString()} QAR` } } },
          scales: {
            x: { ticks: { color: incTextColor, callback: (v) => v.toLocaleString() }, grid: { color: incGridColor } },
            y: { ticks: { color: incTextColor }, grid: { color: incGridColor } }
          }
        }
      })
    },

    renderScoreChart() {
      const canvas = document.getElementById('scoreChart')
      if (!canvas || !this.report) return
      const score = this.report.score || 0
      const color = score>=80?'#16a34a':score>=65?'#2563eb':score>=50?'#ca8a04':'#dc2626'
      const trackColor = this._gc('--surface-3')
      if (this._charts.score) this._charts.score.destroy()
      this._charts.score = new Chart(canvas, {
        type: 'doughnut',
        data: {
          datasets: [{
            data: [score, 100-score],
            backgroundColor: [color, trackColor],
            borderWidth: 0, circumference: 270, rotation: 225,
          }]
        },
        options: { responsive: false, cutout: '75%', plugins: { legend:{display:false}, tooltip:{enabled:false} } }
      })
    },

    // ══════════════════════════════════════════════════════════════════════
    // HELPERS
    // ══════════════════════════════════════════════════════════════════════

    _gc(prop) {
      return getComputedStyle(document.documentElement).getPropertyValue(prop).trim()
    },

    hasCategoryData() {
      return Object.values(this.report?.monthly_summary?.by_category || {}).some(v=>v>0)
    },

    fmt(n) { return this.fmtC(n) },

    fmtC(amountQar) {
      const n = Math.round(amountQar || 0)
      if (!this.selectedCurrency || this.selectedCurrency === 'QAR') return n.toLocaleString() + ' QAR'
      const rate = this.rateCache[this.selectedCurrency]
      if (!rate) return n.toLocaleString() + ' QAR'
      const cur = this.currencies.find(c => c.code === this.selectedCurrency)
      const sym = cur?.symbol || this.selectedCurrency
      const converted = (n * rate).toLocaleString(undefined, { maximumFractionDigits: 0 })
      return `${sym}${converted} (${n.toLocaleString()} QAR)`
    },

    fmtDate(d) {
      return new Date(d).toLocaleDateString('en-GB', { day:'2-digit', month:'short', year:'numeric', hour:'2-digit', minute:'2-digit' })
    },

    currentMonth() {
      return new Date().toLocaleDateString('en-GB', { month:'long', year:'numeric' })
    },

    // ── Live money balance helpers ─────────────────────────────────────────
    salaryAmount()    { return this.user?.salary   || 0 },
    fixedRent()       { return this.user?.rent      || 0 },
    fixedInternet()   { return this.user?.internet  || 0 },
    fixedMobile()     { return this.user?.mobile    || 0 },
    totalFixed()      { return this.fixedRent() + this.fixedInternet() + this.fixedMobile() },
    totalSpentLive()  { return this.expenses.reduce((s, e) => s + (e.amount || 0), 0) },
    moneyLeft()       { return this.salaryAmount() - this.totalFixed() - this.totalSpentLive() },
    moneyLeftPct()    {
      const base = this.salaryAmount() - this.totalFixed()
      if (base <= 0) return 0
      return Math.max(0, Math.min(100, Math.round((this.moneyLeft() / base) * 100)))
    },
    moneyLeftColor()  {
      const pct = this.moneyLeftPct()
      if (pct > 40) return '#059669'
      if (pct > 20) return '#d97706'
      return '#dc2626'
    },
    spentPct()        {
      const base = this.salaryAmount() - this.totalFixed()
      if (base <= 0) return 100
      return Math.max(0, Math.min(100, Math.round((this.totalSpentLive() / base) * 100)))
    },

    lifestyleLabel(t) {
      return { cheap:'💰 Budget Saver', middle:'🏠 Middle Class', rich:'✨ Premium Life' }[t] || ''
    },

    catIcon(cat) {
      return { food:'🍽️', transport:'🚇', gym:'🏋️', clothing:'👕', entertainment:'🎬', savings:'💰', emergency:'🆘', skincare:'✨', other:'📦' }[cat] || '📦'
    },

    catColor(cat) {
      const map = {
        'Food & Groceries':'bg-green-100 text-green-700', 'Restaurants & Delivery':'bg-orange-100 text-orange-700',
        'Transport':'bg-blue-100 text-blue-700', 'Gym & Sports':'bg-purple-100 text-purple-700',
        'Clothing & Shopping':'bg-pink-100 text-pink-700', 'Entertainment':'bg-yellow-100 text-yellow-700',
        'Skincare & Personal Care':'bg-rose-100 text-rose-700', 'Utilities':'bg-gray-100 text-gray-700',
        'Healthcare':'bg-red-100 text-red-700', 'Education':'bg-indigo-100 text-indigo-700',
        'Savings':'bg-emerald-100 text-emerald-700', 'Other':'bg-slate-100 text-slate-700',
      }
      return map[cat] || 'bg-gray-100 text-gray-700'
    },

    catBadgeStyle(cat) {
      const map = {
        'Food & Groceries':         'background:rgba(22,163,74,0.12);color:#16a34a',
        'Restaurants & Delivery':   'background:rgba(249,115,22,0.12);color:#ea580c',
        'Transport':                'background:rgba(37,99,235,0.12);color:#2563eb',
        'Gym & Sports':             'background:rgba(147,51,234,0.12);color:#9333ea',
        'Clothing & Shopping':      'background:rgba(236,72,153,0.12);color:#db2777',
        'Entertainment':            'background:rgba(234,179,8,0.12);color:#ca8a04',
        'Skincare & Personal Care': 'background:rgba(244,63,94,0.12);color:#e11d48',
        'Utilities':                'background:rgba(107,114,128,0.12);color:#6b7280',
        'Healthcare':               'background:rgba(239,68,68,0.12);color:#dc2626',
        'Education':                'background:rgba(99,102,241,0.12);color:#4f46e5',
        'Savings':                  'background:rgba(16,185,129,0.12);color:#059669',
        'Other':                    'background:rgba(100,116,139,0.12);color:#475569',
      }
      return map[cat] || 'background:rgba(100,116,139,0.12);color:#475569'
    },

    scoreClass(score) {
      if (score>=80) return 'bg-green-100 text-green-700'
      if (score>=65) return 'bg-blue-100 text-blue-700'
      if (score>=50) return 'bg-yellow-100 text-yellow-700'
      return 'bg-red-100 text-red-700'
    },

    scoreTextClass(score) {
      if (score>=80) return 'text-green-600'
      if (score>=65) return 'text-blue-600'
      if (score>=50) return 'text-yellow-600'
      return 'text-red-600'
    },

    showToast(msg) {
      this.toast = { show: true, message: msg }
      setTimeout(() => { this.toast.show = false }, 3500)
    },
  }
}
