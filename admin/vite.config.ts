import react from '@vitejs/plugin-react';
import type { ProxyOptions } from 'vite';
import { defineConfig } from 'vitest/config';

// The admin calls the Gateway through this proxy, as if they were one site: the Gateway's CORS list does not
// change. The Origin header is removed, because the Gateway would refuse a browser origin it does not know.
const gateway = process.env.BOOKGO_GATEWAY ?? 'http://localhost:8080';
const proxy: Record<string, ProxyOptions> = {
  '/api': {
    target: gateway,
    changeOrigin: true,
    configure: (server) => server.on('proxyReq', (request) => request.removeHeader('origin')),
  },
};

export default defineConfig({
  plugins: [react()],
  server: { port: 5173, strictPort: true, proxy },
  preview: { port: 4173, strictPort: true, proxy },
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'],
    css: false,
    restoreMocks: true,
  },
});
