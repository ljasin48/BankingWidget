import type { ReactNode } from "react";

export const metadata = {
  title: "Banking snapshot",
  description: "Stores the latest banking snapshot for the iPhone widget.",
  robots: { index: false, follow: false },
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body
        style={{
          margin: 0,
          minHeight: "100vh",
          background: "#0b0f0c",
          color: "#f4f7f4",
          fontFamily: "ui-sans-serif, system-ui, sans-serif",
        }}
      >
        {children}
      </body>
    </html>
  );
}
