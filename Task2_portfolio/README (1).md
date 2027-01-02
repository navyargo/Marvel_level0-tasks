# Navya · Hackathons & projects

My personal portfolio: a timeline of the hackathons and events I've taken part in, the projects I built there, and live stats from GitHub.

**Stack:** Next.js 15 (App Router) · React 19 · TypeScript · Tailwind CSS 3 · Upstash Redis · Vercel. Runs on Node 18.18+.

## Features

- **Hackathon timeline**: newest first, expandable cards (↑ ↓ Home End to move between events), confetti on wins
- **Live GitHub data** (ISR, refreshed hourly with no redeploy): stars, last commit, language share, new public repos, contribution heatmap with each event's commit burst
- **Admin dashboard** at `/admin`: add, edit and delete events, projects and profile details; changes go live immediately
- **⌘K / Ctrl+K command menu**: jump to sections, copy email, toggle theme, open projects
- Terminal-style intro, cursor spotlight (desktop), scroll progress, active-section nav, filter projects by technology
- Dark/light mode, mobile-first, keyboard accessible, respects `prefers-reduced-motion`, SEO metadata, sitemap and generated social preview image

## How content works

| Source | Used for |
|---|---|
| Redis database (edited at `/admin`) | Live content |
| [`src/data/portfolio.ts`](src/data/portfolio.ts) | Seeds the database, and is the fallback whenever the database isn't connected |
| GitHub API (cached for 1 hour) | Stars, last commit, languages, new repos, heatmap |
| [`src/data/github-snapshot.json`](src/data/github-snapshot.json) | Fallback when the GitHub API is rate-limited or unavailable |

## Add a new hackathon

**From the browser (no code):** open `/admin`, sign in, click **+ Add event**, fill in the form and press **Save & publish**. The site updates straight away.

**From code:** add an object to the `events` array in `src/data/portfolio.ts` and push. Vercel redeploys automatically. Note that once the database holds content, the site shows the database version: use **Seed from file** in `/admin` to copy the file's content into the database.

```ts
{
  id: "my-project",              // unique, lowercase-with-dashes
  event: "Some Hackathon 2027",
  kind: "Hackathon",             // or "Competition" | "Paper presentation"
  date: "2027-02",               // YYYY-MM or YYYY-MM-DD
  project: "My Project",
  tagline: "One line pitch.",
  problem: "The problem it solves.",
  contribution: "Frontend",      // optional
  stack: ["Next.js", "TypeScript"],
  team: "Team of 3",             // optional, no names without consent
  result: "Winner",              // optional, leave out if none
  repo: "https://github.com/navyargo/my-project", // optional
  demo: "https://…",             // optional
  image: "/screens/my-project.webp", // optional, put the file in public/screens
},
```

## Environment variables

Copy `.env.example` to `.env.local` for local development. Set the same names in Vercel → Project → Settings → Environment Variables.

| Name | Required | Purpose |
|---|---|---|
| `ADMIN_PASSWORD` | for `/admin` | Admin sign-in password. `/admin` is disabled without it. |
| `SESSION_SECRET` | no | Separate key for signing session cookies. |
| `KV_REST_API_URL`, `KV_REST_API_TOKEN` | for saving | Added automatically by the Vercel Upstash integration. |
| `GITHUB_TOKEN` | no | Higher GitHub rate limits and a live contribution calendar. |

## Develop

```bash
npm install
npm run dev        # http://localhost:3000
npm run lint
npm run typecheck
npm run build
```

Copy `src/data/portfolio.ts` into the database (same as **Seed from file** in `/admin`):

```bash
vercel env pull .env.local   # gets KV_REST_API_URL / KV_REST_API_TOKEN (git-ignored)
set -a; . ./.env.local; set +a; npm run seed
```

Refresh the GitHub fallback snapshot:

```bash
GITHUB_TOKEN=$(gh auth token) node scripts/snapshot-github.mjs
```

## Security notes

- The admin password lives only in environment variables. Sessions are signed, HttpOnly, `SameSite=Strict` cookies that last 8 hours.
- Logins are rate-limited to 5 attempts per IP per 15 minutes.
- All admin input is validated server-side, and links must be `http(s)`.
- `.env*` files are git-ignored.
Git Repo:https://github.com/navyargo/portfolio
