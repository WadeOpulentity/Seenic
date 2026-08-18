import type { Metadata } from "next";
import Link from "next/link";
import styles from "../legal.module.css";

export const metadata: Metadata = {
  title: "Terms of Service — Seenic",
  description: "The rules for using Seenic.",
};

export default function TermsPage() {
  return (
    <main className={styles.page}>
      <Link href="/" className={styles.back}>← Back to Seenic</Link>
      <h1>Terms of Service</h1>
      <p className={styles.updated}>Last updated: August 18, 2026</p>

      <p>
        By creating an account or using Seenic, you agree to these Terms. If you do not agree,
        please do not use the app.
      </p>

      <h2>Your account</h2>
      <p>
        You must be at least 13 years old. You are responsible for your account and for keeping
        your credentials secure. You can delete your account at any time in Settings.
      </p>

      <h2>Your content</h2>
      <p>
        You own the photos and text you post. By posting, you grant Seenic a non-exclusive,
        worldwide, royalty-free license to host, display, and distribute that content within the
        app and in promoting it. Only post content you created or have the right to share.
      </p>

      <h2>Community rules — zero tolerance for objectionable content</h2>
      <p>
        Seenic has no tolerance for objectionable content or abusive behavior. You may not post
        content that is:
      </p>
      <ul>
        <li>Sexually explicit, or exploitative of minors in any form;</li>
        <li>Harassing, threatening, hateful, or targeting others;</li>
        <li>Violent, gory, or promoting self-harm;</li>
        <li>Spam, scams, or deliberate misinformation;</li>
        <li>Infringing someone else&apos;s copyright, privacy, or other rights;</li>
        <li>Illegal, or encouraging illegal activity (including trespassing to reach a viewpoint).</li>
      </ul>
      <p>
        Every post and comment can be reported in-app, and any user can be blocked. We review
        reports within 24 hours, remove content that violates these rules, and terminate the
        accounts of repeat or egregious offenders.
      </p>

      <h2>Safety outdoors</h2>
      <p>
        Scenic places can be remote or hazardous. Routes and places shown in Seenic are
        user-generated suggestions, not professional guidance. Check conditions, obey posted
        signs and closures, and use your own judgment. You use Seenic and visit locations at
        your own risk. Do not interact with the app while driving.
      </p>

      <h2>Our service</h2>
      <p>
        Seenic is provided &quot;as is&quot; without warranties. We may modify, suspend, or discontinue
        features at any time. To the fullest extent permitted by law, Seenic is not liable for
        indirect or consequential damages arising from your use of the app.
      </p>

      <h2>Termination</h2>
      <p>
        We may suspend or terminate accounts that violate these Terms. You may stop using
        Seenic and delete your account at any time.
      </p>

      <h2>Changes</h2>
      <p>
        We&apos;ll post updates to these Terms here. Continuing to use Seenic after changes take
        effect means you accept them.
      </p>

      <h2>Contact</h2>
      <p>
        Questions? Email <a href="mailto:seenicbusiness@gmail.com">seenicbusiness@gmail.com</a>.
      </p>
    </main>
  );
}
