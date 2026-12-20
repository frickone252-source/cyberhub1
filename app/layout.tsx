import './globals.css';
import type { Metadata } from 'next';
export const metadata: Metadata = { title: 'CYBERHUB — управление игровым клубом', description: 'Единая цифровая платформа для компьютерных клубов и игроков.' };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="ru"><body>{children}</body></html>; }
