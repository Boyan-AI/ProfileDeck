import Foundation

/// ProfileDeck 内置的新标签页 HTML，不依赖远程首页资源。
enum NewTabPage {
    static let html = #"""
    <!doctype html>
    <html lang="zh-CN">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title>新标签页</title>
      <style>
        :root {
          color-scheme: light dark;
          --canvas: #ffffff;
          --ink: #242424;
          --muted: #767676;
          --card: #f2f2f2;
          --card-hover: #e8e8e8;
          --border: #e8e8e8;
        }
        @media (prefers-color-scheme: dark) {
          :root {
            --canvas: #1e1e1e;
            --ink: #f2f2f2;
            --muted: #a5a5a5;
            --card: #2b2b2b;
            --card-hover: #363636;
            --border: #3a3a3a;
          }
        }
        * { box-sizing: border-box; }
        html, body { width: 100%; height: 100%; margin: 0; }
        body {
          display: grid;
          place-items: center;
          background: var(--canvas);
          color: var(--ink);
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "PingFang SC", sans-serif;
          -webkit-font-smoothing: antialiased;
        }
        main {
          width: min(720px, calc(100vw - 64px));
          transform: translateY(-3vh);
          text-align: center;
        }
        .globe {
          width: 70px;
          height: 70px;
          margin: 0 auto 22px;
          color: var(--muted);
        }
        h1 {
          margin: 0 0 30px;
          font-size: 28px;
          font-weight: 680;
          letter-spacing: -0.02em;
        }
        .links {
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 18px;
        }
        a {
          display: grid;
          min-height: 132px;
          place-items: center;
          align-content: center;
          gap: 15px;
          border: 1px solid var(--border);
          border-radius: 12px;
          background: var(--card);
          color: var(--ink);
          text-decoration: none;
          transition: background 120ms ease, transform 120ms ease;
        }
        a:hover { background: var(--card-hover); transform: translateY(-1px); }
        a:focus-visible { outline: 3px solid #7da7ff; outline-offset: 2px; }
        .link-icon {
          width: 34px;
          height: 34px;
          display: grid;
          place-items: center;
          font-size: 28px;
          line-height: 1;
        }
        .link-title { font-size: 17px; font-weight: 520; }
        @media (max-width: 620px) {
          .links { grid-template-columns: 1fr; }
          a { min-height: 86px; }
        }
      </style>
    </head>
    <body>
      <main>
        <svg class="globe" viewBox="0 0 64 64" aria-hidden="true">
          <circle cx="32" cy="32" r="27" fill="none" stroke="currentColor" stroke-width="4"/>
          <ellipse cx="32" cy="32" rx="12" ry="27" fill="none" stroke="currentColor" stroke-width="4"/>
          <path d="M7 24h50M7 40h50" fill="none" stroke="currentColor" stroke-width="4"/>
        </svg>
        <h1>新标签页</h1>
        <nav class="links" aria-label="快捷入口">
          <a href="https://anyrouter.top/" aria-label="打开 AnyRouter">
            <span class="link-icon">◎</span>
            <span class="link-title">AnyRouter</span>
          </a>
          <a href="https://github.com/" aria-label="打开 GitHub">
            <span class="link-icon">⌘</span>
            <span class="link-title">GitHub</span>
          </a>
          <a href="https://linux.do/" aria-label="打开 Linux.do">
            <span class="link-icon">▢</span>
            <span class="link-title">Linux.do</span>
          </a>
        </nav>
      </main>
    </body>
    </html>
    """#
}
