import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  server: {
    allowedHosts: ['4174-ii1r72kiocte1vn5ao6i1-7cf544b8.us5.manus.computer'],
  },
  build: { target: 'safari13' }
});
