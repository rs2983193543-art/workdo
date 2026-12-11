/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      colors: {
        alabaster: '#FAF7F2',
        sand: '#F2ECE1',
        borderWarm: '#E6DFD3',
        terracotta: '#D96B43',
        terracottaHover: '#C25932',
        ochre: '#E5A93C',
        espresso: '#231F1E',
        taupe: '#787067',
        sage: '#4A6B53',
        umber: '#5C4D42',
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', '-apple-system', 'sans-serif'],
      },
    },
  },
  plugins: [],
}
