import { defineConfig } from 'vite';

export default defineConfig({
    server: {
        port: 5002,
        host: true,
        open: true,
        proxy: {
            '/api': {
                target: 'http://localhost:5000',
                changeOrigin: true,
            }
        }
    }
});
