import { fileURLToPath } from 'node:url';
import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';

const workspace = fileURLToPath(new URL('../', import.meta.url));
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, workspace, '');
  return {
    envDir: workspace,
    plugins: [react()],
    server: {
      host: '127.0.0.1',
      strictPort: true,
      proxy: { '/api': { target: 'http://127.0.0.1:' + (process.env.PORT ?? env.PORT ?? '3001') } },
    },
  };
});
