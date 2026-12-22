import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "FOOTBALL IMPOSTER", description: "친구들과 즐기는 축구선수 추리 게임" };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="ko"><body>{children}</body></html>; }