"use client";

import Image from "next/image";
import { motion } from "framer-motion";
import { useState } from "react";

/* ================================================================
   UNSPLASH HELPER
   ================================================================ */
const u = (id: string, w = 800) =>
  `https://images.unsplash.com/${id}?auto=format&fit=crop&w=${w}&q=80`;

/* ================================================================
   IMAGE DATA
   ================================================================ */
const heroBg = u("photo-1470071459604-3b5ec3a7fe05", 1920);

const feedPhotos = [
  { src: u("photo-1441974231531-c6227db76b6e", 400), title: "Hidden Falls Trail", loc: "Jackson, WY", user: "maya_r" },
  { src: u("photo-1527549993586-dff825b37782", 400), title: "Sunset at the Buttes", loc: "Sedona, AZ", user: "trail.alex" },
  { src: u("photo-1464822759023-fed622ff2c3b", 400), title: "Summit View", loc: "Banff, AB", user: "ryan.peaks" },
  { src: u("photo-1490730141103-6cac27aaab94", 400), title: "Golden Meadow", loc: "Tuscany, IT", user: "elenaw" },
  { src: u("photo-1501785888041-af3ef285b470", 400), title: "Mirror Lake Dawn", loc: "Queenstown, NZ", user: "jk_photo" },
  { src: u("photo-1500534314209-a25ddb2bd429", 400), title: "Desert Solitude", loc: "Joshua Tree, CA", user: "desert.eye" },
  { src: u("photo-1506905925346-21bda4d32df4", 400), title: "Above the Clouds", loc: "Lauterbrunnen, CH", user: "luca_b" },
  { src: u("photo-1469474968028-56623f02e42e", 400), title: "The Winding Road", loc: "Dolomites, IT", user: "road.less" },
];

const discoveryData = [
  {
    src: u("photo-1441974231531-c6227db76b6e", 700),
    alt: "Sunlit forest path",
    title: "Around the corner",
    desc: "Hidden gems in your own backyard. The overlook ten minutes from your house you've driven past a hundred times.",
  },
  {
    src: u("photo-1469474968028-56623f02e42e", 700),
    alt: "Winding mountain road through valley",
    title: "Along the way",
    desc: "Planning a road trip? See what's waiting between here and there. Every mile has something you didn't know about.",
  },
  {
    src: u("photo-1464822759023-fed622ff2c3b", 700),
    alt: "Towering mountain peak",
    title: "Across the world",
    desc: "Dream bigger. From the Dolomites to the Ozarks, scroll through places most people will never know exist.",
  },
];

/* ================================================================
   ANIMATION WRAPPER
   ================================================================ */
function FadeIn({
  children,
  className = "",
  delay = 0,
}: {
  children: React.ReactNode;
  className?: string;
  delay?: number;
}) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 30 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-80px" }}
      transition={{ duration: 0.8, delay, ease: [0.22, 1, 0.36, 1] }}
      className={className}
    >
      {children}
    </motion.div>
  );
}

/* ================================================================
   iPHONE MOCKUP — Adapted from EspressoMyTini's proven component
   Uses real screenshot inside a proper device frame with side buttons
   ================================================================ */
function PhoneMockup({
  screenshot = "/espressomytini-demo.png",
  alt = "Seenic app preview",
  className = "",
}: {
  screenshot?: string;
  alt?: string;
  className?: string;
}) {
  const width = 340;
  const height = 694;

  return (
    <div className={`relative ${className}`} style={{ width, height }}>
      {/* Phone Frame — outer titanium bezel */}
      <div className="absolute inset-0 rounded-[52px] bg-gradient-to-b from-zinc-100 via-zinc-200 to-zinc-300 p-[3px] shadow-2xl">
        {/* Inner dark frame */}
        <div className="h-full w-full rounded-[49px] bg-[#1a1a1c] p-[9px]">
          {/* Screen */}
          <div className="relative h-full w-full overflow-hidden rounded-[40px] bg-bg">
            {/* Blank placeholder screen */}
            <div className="absolute inset-0 bg-gradient-to-b from-[#f5f2ec] to-[#ede8df]" />
            {/* Screen glare */}
            <div className="absolute inset-0 pointer-events-none bg-gradient-to-br from-white/[0.12] via-transparent to-transparent" />
          </div>
        </div>
      </div>

      {/* Side buttons — Volume */}
      <div className="absolute -left-[2px] top-[120px] h-9 w-[3px] rounded-l-sm bg-zinc-300" />
      <div className="absolute -left-[2px] top-[168px] h-16 w-[3px] rounded-l-sm bg-zinc-300" />
      <div className="absolute -left-[2px] top-[228px] h-16 w-[3px] rounded-l-sm bg-zinc-300" />

      {/* Side buttons — Power */}
      <div className="absolute -right-[2px] top-[195px] h-24 w-[3px] rounded-r-sm bg-zinc-300" />
    </div>
  );
}

/* ================================================================
   HERO — Full-bleed landscape BG + iPhone mockup
   ================================================================ */
function Hero() {
  const [email, setEmail] = useState("");
  const [submitted, setSubmitted] = useState(false);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (email) setSubmitted(true);
  };

  return (
    <section className="relative min-h-screen overflow-hidden">
      {/* Background landscape */}
      <Image
        src={heroBg}
        alt="Lush green valley with morning mist"
        fill
        className="object-cover"
        priority
        sizes="100vw"
      />

      {/* Overlays for text readability — layered for depth */}
      <div className="absolute inset-0 bg-black/25" />
      <div className="absolute inset-0 bg-gradient-to-r from-black/50 via-black/20 to-transparent" />
      <div className="absolute inset-0 bg-gradient-to-t from-black/60 via-black/10 to-black/30" />

{/* No fade — clean hard cut, image shows fully */}

      {/* Nav */}
      <motion.nav
        initial={{ opacity: 0, y: -20 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.7, delay: 0.2 }}
        className="relative z-30 px-8 py-7"
      >
        <div className="max-w-7xl mx-auto flex items-center justify-between">
          <div className="hidden sm:flex items-center gap-12">
            {["Discover", "How it works"].map((item) => (
              <a
                key={item}
                href={`#${item.toLowerCase().replace(/ /g, "-")}`}
                className="font-body text-lg text-white/80 hover:text-white transition-colors duration-300"
                style={{ textShadow: "0 1px 6px rgba(0,0,0,0.3)" }}
              >
                {item}
              </a>
            ))}
          </div>
          <motion.a
            href="#join"
            whileHover={{ scale: 1.03 }}
            whileTap={{ scale: 0.97 }}
            className="rounded-full px-8 py-3 font-body text-lg font-medium text-white border border-white/30 hover:bg-white/10 transition-all duration-300 cursor-pointer"
            style={{ textShadow: "0 1px 6px rgba(0,0,0,0.3)" }}
          >
            Join waitlist
          </motion.a>
        </div>
      </motion.nav>

      {/* Hero content */}
      <div className="relative z-10 flex items-center" style={{ minHeight: "calc(100vh - 80px)" }}>
        <div className="max-w-7xl mx-auto px-8 w-full grid lg:grid-cols-2 gap-10 lg:gap-20 items-center">
          {/* Text side */}
          <div>
            <motion.h1
              initial={{ opacity: 0, y: 30 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 1, delay: 0.4, ease: [0.22, 1, 0.36, 1] }}
              className="font-display italic font-light text-8xl sm:text-9xl lg:text-[10rem] xl:text-[12rem] text-white leading-[0.85] tracking-tight drop-shadow-lg"
              style={{ textShadow: "0 4px 30px rgba(0,0,0,0.3)" }}
            >
              Seenic
            </motion.h1>

            <motion.p
              initial={{ opacity: 0, y: 15 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.7, delay: 0.65 }}
              className="font-display italic text-2xl sm:text-3xl lg:text-4xl text-white/80 mt-4 tracking-tight font-light"
              style={{ textShadow: "0 2px 12px rgba(0,0,0,0.3)" }}
            >
              Embrace Reality
            </motion.p>

            <motion.p
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.7, delay: 0.85 }}
              className="font-body text-lg sm:text-xl text-white/80 max-w-lg leading-relaxed mt-8"
              style={{ textShadow: "0 1px 8px rgba(0,0,0,0.3)" }}
            >
              Discover real places shared by real people. Scroll through the
              world&apos;s most beautiful views and find your next unforgettable
              moment.
            </motion.p>

            <motion.div
              initial={{ opacity: 0, y: 15 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.6, delay: 1.05 }}
              className="mt-10 max-w-md"
            >
              {!submitted ? (
                <form
                  onSubmit={handleSubmit}
                  className="rounded-full p-1.5 flex items-center bg-white/15 backdrop-blur-md border border-white/20"
                >
                  <input
                    type="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    placeholder="Your email"
                    required
                    className="flex-1 bg-transparent px-5 py-3 font-body text-[15px] text-white placeholder:text-white/50 focus:outline-none min-w-0"
                  />
                  <motion.button
                    type="submit"
                    whileHover={{ scale: 1.03 }}
                    whileTap={{ scale: 0.97 }}
                    className="rounded-full px-7 py-3 font-body text-sm font-medium text-white shrink-0 cursor-pointer transition-shadow duration-300 hover:shadow-lg"
                    style={{
                      background: "linear-gradient(135deg, var(--golden) 0%, var(--golden-warm) 100%)",
                      boxShadow: "0 4px 16px rgba(201, 150, 90, 0.25)",
                    }}
                  >
                    Join waitlist
                  </motion.button>
                </form>
              ) : (
                <motion.div
                  initial={{ opacity: 0, scale: 0.95 }}
                  animate={{ opacity: 1, scale: 1 }}
                  className="rounded-2xl py-5 px-7 bg-white/15 backdrop-blur-md border border-white/20"
                >
                  <p className="font-display italic text-xl text-white">You&apos;re in.</p>
                  <p className="font-body text-sm text-white/70 mt-1">
                    We&apos;ll let you know when it&apos;s time to explore.
                  </p>
                </motion.div>
              )}
            </motion.div>
          </div>

          {/* Phone side */}
          <motion.div
            initial={{ opacity: 0, y: 50 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 1, delay: 0.6, ease: [0.22, 1, 0.36, 1] }}
            className="flex justify-center lg:justify-end"
          >
            <PhoneMockup />
          </motion.div>
        </div>
      </div>
    </section>
  );
}

/* ================================================================
   INTRO / PHILOSOPHY
   ================================================================ */
function Intro() {
  return (
    <section className="pt-24 sm:pt-32 pb-8 px-8">
      <div className="max-w-4xl mx-auto text-center">
        <FadeIn>
          <p className="font-display italic text-5xl sm:text-6xl md:text-7xl font-light text-text leading-[1.15]">
            A scene you never knew existed.
          </p>
        </FadeIn>
      </div>

      {/* Featured wide image */}
      <FadeIn delay={0.2}>
        <div className="max-w-6xl mx-auto mt-18 sm:mt-24">
          <div className="relative w-full aspect-[2.2/1] rounded-3xl overflow-hidden photo-card">
            <Image
              src={u("photo-1501785888041-af3ef285b470", 1400)}
              alt="Stunning mountain lake at dawn with perfect reflections"
              fill
              className="object-cover"
              sizes="(max-width: 768px) 100vw, 1100px"
            />
            <div className="absolute inset-0 bg-gradient-to-t from-black/30 via-transparent to-transparent" />
            <div className="absolute bottom-0 left-0 right-0 p-6 sm:p-8 flex items-end justify-between">
              <div>
                <p className="font-display italic text-xl sm:text-2xl text-white font-medium">
                  Mirror Lake at Dawn
                </p>
                <p className="font-body text-sm text-white/60 mt-1">
                  Queenstown, New Zealand
                </p>
              </div>
              <div className="font-body text-xs text-white/40">@jk_photo</div>
            </div>
          </div>
        </div>
      </FadeIn>
    </section>
  );
}

/* ================================================================
   THE FEED — Infinite scrolling gallery
   ================================================================ */
function TheFeed() {
  const doubled = [...feedPhotos, ...feedPhotos];

  return (
    <section id="discover" className="py-28 sm:py-36 px-8 overflow-hidden">
      <div className="max-w-6xl mx-auto mb-16">
        <FadeIn>
          <p className="font-body text-sm tracking-[0.25em] uppercase text-text-muted mb-5">
            The feed
          </p>
        </FadeIn>
        <div className="grid md:grid-cols-2 gap-6">
          <FadeIn delay={0.05}>
            <h2 className="font-display italic text-5xl sm:text-6xl md:text-7xl font-light text-text leading-[1.05]">
              Your new favorite scroll
            </h2>
          </FadeIn>
          <FadeIn delay={0.15}>
            <div className="md:pt-4">
              <p className="font-body text-lg sm:text-xl text-text-soft leading-relaxed">
                Same familiar scroll. Completely different world. Every post is a
                real place, shared by someone who stood there and
                thought&nbsp;&mdash; <em className="font-display italic text-text">everyone needs to see this.</em>
              </p>
            </div>
          </FadeIn>
        </div>
      </div>

      <FadeIn delay={0.2}>
        <div className="relative -mx-6">
          <div className="absolute left-0 top-0 bottom-0 w-20 z-10 pointer-events-none"
            style={{ background: "linear-gradient(to right, var(--bg), transparent)" }} />
          <div className="absolute right-0 top-0 bottom-0 w-20 z-10 pointer-events-none"
            style={{ background: "linear-gradient(to left, var(--bg), transparent)" }} />

          <div className="feed-scroll">
            {doubled.map((photo, i) => (
              <div key={i} className="shrink-0 w-[240px] sm:w-[270px] group cursor-default">
                <div className="photo-card relative aspect-[3/4] mb-3">
                  <Image
                    src={photo.src}
                    alt={photo.title}
                    fill
                    className="object-cover transition-transform duration-700 group-hover:scale-105"
                    sizes="270px"
                  />
                  <div className="absolute inset-0 bg-gradient-to-t from-black/45 via-black/10 to-transparent opacity-80 group-hover:opacity-100 transition-opacity duration-500" />
                  <div className="absolute bottom-0 inset-x-0 p-4">
                    <p className="font-body text-[13px] text-white font-medium leading-tight">{photo.title}</p>
                    <p className="font-body text-[11px] text-white/55 mt-1">{photo.loc} &middot; @{photo.user}</p>
                  </div>
                </div>
              </div>
            ))}
          </div>
        </div>
      </FadeIn>
    </section>
  );
}

/* ================================================================
   DISCOVERY MODES
   ================================================================ */
function DiscoveryModes() {
  return (
    <section id="how-it-works" className="py-24 sm:py-32 px-6">
      <div className="max-w-5xl mx-auto">
        <FadeIn>
          <div className="text-center mb-14">
            <p className="font-body text-[13px] tracking-[0.25em] uppercase text-text-muted mb-4">
              Discovery
            </p>
            <h2 className="font-display italic text-4xl sm:text-5xl md:text-6xl font-light text-text">
              Find your next view
            </h2>
          </div>
        </FadeIn>

        <div className="grid sm:grid-cols-3 gap-5 lg:gap-7">
          {discoveryData.map((item, i) => (
            <FadeIn key={i} delay={i * 0.1}>
              <motion.div
                whileHover={{ y: -6 }}
                transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
                className="group cursor-default"
              >
                <div className="photo-card relative aspect-[3/4] mb-5 overflow-hidden">
                  <Image
                    src={item.src}
                    alt={item.alt}
                    fill
                    className="object-cover transition-transform duration-700 group-hover:scale-[1.04]"
                    sizes="(max-width: 640px) 100vw, 33vw"
                  />
                  <div className="absolute inset-0 bg-gradient-to-t from-black/40 via-transparent to-transparent" />
                </div>
                <h3 className="font-display italic text-3xl sm:text-[2rem] font-medium text-text mb-3">
                  {item.title}
                </h3>
                <p className="font-body text-base sm:text-lg text-text-soft leading-relaxed">{item.desc}</p>
              </motion.div>
            </FadeIn>
          ))}
        </div>
      </div>
    </section>
  );
}

/* ================================================================
   CTA / WAITLIST
   ================================================================ */
function CTA() {
  const [email, setEmail] = useState("");
  const [submitted, setSubmitted] = useState(false);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (email) setSubmitted(true);
  };

  return (
    <section id="join" className="py-28 sm:py-36 px-6">
      <div className="max-w-2xl mx-auto text-center">
        <FadeIn>
          <h2 className="font-display italic text-5xl sm:text-6xl md:text-7xl lg:text-8xl font-light text-text leading-[0.9]">
            Reality is waiting
          </h2>
        </FadeIn>
        <FadeIn delay={0.1}>
          <p className="font-body text-base sm:text-lg text-text-soft mt-6 mb-10">
            Be the first to discover what&apos;s out there.
          </p>
        </FadeIn>
        <FadeIn delay={0.2}>
          {!submitted ? (
            <form
              onSubmit={handleSubmit}
              className="glass-strong rounded-full p-1.5 sm:p-2 flex items-center max-w-md mx-auto"
            >
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="Your email"
                required
                className="flex-1 bg-transparent px-5 py-3 font-body text-[15px] text-text placeholder:text-text-muted/50 focus:outline-none min-w-0"
              />
              <motion.button
                type="submit"
                whileHover={{ scale: 1.03 }}
                whileTap={{ scale: 0.97 }}
                className="rounded-full px-7 py-3 font-body text-sm font-medium text-white shrink-0 cursor-pointer transition-shadow duration-300 hover:shadow-lg"
                style={{
                  background: "linear-gradient(135deg, var(--golden) 0%, var(--golden-warm) 100%)",
                  boxShadow: "0 4px 16px rgba(201, 150, 90, 0.25)",
                }}
              >
                Join
              </motion.button>
            </form>
          ) : (
            <motion.div
              initial={{ opacity: 0, scale: 0.95 }}
              animate={{ opacity: 1, scale: 1 }}
              className="glass-strong rounded-2xl py-6 px-8 max-w-md mx-auto"
            >
              <p className="font-display italic text-xl text-text">You&apos;re in.</p>
              <p className="font-body text-sm text-text-soft mt-1">
                We&apos;ll let you know when it&apos;s time to explore.
              </p>
            </motion.div>
          )}
        </FadeIn>
      </div>
    </section>
  );
}

/* ================================================================
   FOOTER
   ================================================================ */
function Footer() {
  return (
    <footer className="pb-12 px-6">
      <div className="section-break mb-10" />
      <div className="max-w-5xl mx-auto flex flex-col sm:flex-row items-center justify-between gap-4">
        <span className="font-display italic text-xl text-text font-medium">Seenic</span>
        <p className="font-body text-xs text-text-muted">
          &copy; {new Date().getFullYear()} Seenic. Embrace reality.
        </p>
      </div>
    </footer>
  );
}

/* ================================================================
   PAGE
   ================================================================ */
export default function Home() {
  return (
    <main>
      <Hero />
      <Intro />
      <div className="section-break" />
      <TheFeed />
      <div className="section-break" />
      <DiscoveryModes />
      <CTA />
      <Footer />
    </main>
  );
}
