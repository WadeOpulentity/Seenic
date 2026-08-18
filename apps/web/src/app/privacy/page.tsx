import type { Metadata } from "next";
import Link from "next/link";
import styles from "../legal.module.css";

export const metadata: Metadata = {
  title: "Privacy Policy — Seenic",
  description: "How Seenic collects, uses, and protects your information.",
};

export default function PrivacyPage() {
  return (
    <main className={styles.page}>
      <Link href="/" className={styles.back}>← Back to Seenic</Link>
      <h1>Privacy Policy</h1>
      <p className={styles.updated}>Last updated: August 18, 2026</p>

      <p>
        Seenic (&quot;we&quot;, &quot;us&quot;) is a scenic-place discovery and photo-sharing app.
        This policy explains what we collect, why, and the choices you have.
      </p>

      <h2>Information we collect</h2>
      <ul>
        <li><strong>Account details</strong> — email address, display name, username, and optional profile photo, bio, and interests.</li>
        <li><strong>Content you share</strong> — photos, titles, descriptions, comments, and the place a post is about. Posts are public by design.</li>
        <li><strong>Location data</strong> — the location you attach to a post, and (only with your permission and only while a saved route is active) your device location to track route progress. We never sell location data or use it for advertising.</li>
        <li><strong>Usage data</strong> — likes, saves, follows, and routes you build, so the app can work as a travel log.</li>
      </ul>

      <h2>How we use it</h2>
      <ul>
        <li>To operate the app: showing your posts, feeds, maps, routes, and notifications.</li>
        <li>To keep the community safe: reviewing reported content and enforcing our Terms.</li>
        <li>To communicate with you about your account (e.g. password resets).</li>
      </ul>
      <p>We do not sell your personal information, and we do not show third-party ads.</p>

      <h2>Where your data lives</h2>
      <p>
        Your data is stored with Supabase (our backend provider) on infrastructure hosted in the
        United States, protected by row-level security so only you can modify your own data.
      </p>

      <h2>Sharing</h2>
      <p>
        Public posts, comments, your profile, and public routes are visible to other users.
        We share data with service providers only as needed to run Seenic, and with authorities
        only when legally required.
      </p>

      <h2>Your choices</h2>
      <ul>
        <li><strong>Delete your account</strong> any time in Settings → Delete Account. This permanently removes your profile, posts, comments, likes, routes, and all other personal data.</li>
        <li><strong>Control location access</strong> in iOS Settings at any time.</li>
        <li><strong>Block or report</strong> any user or content directly in the app.</li>
        <li><strong>Access or correction requests</strong> — email us and we&apos;ll help.</li>
      </ul>

      <h2>Children</h2>
      <p>Seenic is not directed at children under 13, and we do not knowingly collect their data.</p>

      <h2>Changes</h2>
      <p>We&apos;ll post any changes to this policy here and update the date above.</p>

      <h2>Contact</h2>
      <p>
        Questions? Email <a href="mailto:seenicbusiness@gmail.com">seenicbusiness@gmail.com</a>.
      </p>
    </main>
  );
}
