/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        qatar: {
          maroon: '#8D1B3D',
          dark: '#5C0F27',
          light: '#B5294E',
          gold: '#C9A227',
          cream: '#F5E6C8',
        }
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', 'sans-serif'],
      }
    },
  },
  plugins: [],
}
