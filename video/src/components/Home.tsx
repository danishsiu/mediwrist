import React from 'react';

/** A warm, lived-in living room, morning light from the window. */
export const HomeRoom: React.FC<{children?: React.ReactNode; light?: number}> = ({children, light = 1}) => (
  <svg viewBox="0 0 1920 1080" width={1920} height={1080} style={{position: 'absolute', inset: 0}}>
    <defs>
      <linearGradient id="wall" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#F6F0E8" />
        <stop offset="1" stopColor="#EADFD1" />
      </linearGradient>
      <linearGradient id="floor" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#C9A27F" />
        <stop offset="1" stopColor="#B48D6B" />
      </linearGradient>
      <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#D7E6F0" />
        <stop offset="1" stopColor="#F4F2EA" />
      </linearGradient>
      <linearGradient id="beam" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stopColor="#FFF8E8" stopOpacity="0.75" />
        <stop offset="1" stopColor="#FFF8E8" stopOpacity="0" />
      </linearGradient>
      <radialGradient id="lampGlow">
        <stop offset="0" stopColor="#FFE6B8" stopOpacity="0.8" />
        <stop offset="1" stopColor="#FFE6B8" stopOpacity="0" />
      </radialGradient>
    </defs>
    <rect width={1920} height={1080} fill="url(#wall)" />
    {/* window */}
    <rect x={170} y={150} width={470} height={520} rx={6} fill="#FBF8F3" />
    <rect x={194} y={174} width={422} height={472} fill="url(#sky)" />
    <path d="M 194 520 Q 300 470 420 500 T 616 480 L 616 646 L 194 646 Z" fill="#C6D7C2" opacity={0.7} />
    <rect x={400} y={174} width={12} height={472} fill="#FBF8F3" />
    <rect x={194} y={404} width={422} height={12} fill="#FBF8F3" />
    <rect x={120} y={130} width={90} height={680} rx={20} fill="#E3D3BF" />
    <rect x={604} y={130} width={90} height={680} rx={20} fill="#E3D3BF" />
    <rect x={100} y={118} width={620} height={14} rx={7} fill="#A88C70" />
    {/* frames and clock */}
    <rect x={880} y={250} width={180} height={220} rx={6} fill="#FBF8F3" stroke="#B89C80" strokeWidth={8} />
    <rect x={904} y={274} width={132} height={172} fill="#D8C7B2" />
    <circle cx={970} cy={340} r={30} fill="#E7D9C6" />
    <rect x={1090} y={300} width={140} height={170} rx={6} fill="#FBF8F3" stroke="#B89C80" strokeWidth={8} />
    <rect x={1110} y={320} width={100} height={130} fill="#C9D3C4" />
    <circle cx={1420} cy={300} r={62} fill="#FBF8F3" stroke="#8D7660" strokeWidth={8} />
    <line x1={1420} y1={300} x2={1420} y2={258} stroke="#4C4038" strokeWidth={6} strokeLinecap="round" />
    <line x1={1420} y1={300} x2={1446} y2={312} stroke="#4C4038" strokeWidth={6} strokeLinecap="round" />
    {/* floor */}
    <rect x={0} y={812} width={1920} height={268} fill="url(#floor)" />
    {[880, 960, 1050].map((y) => (
      <line key={y} x1={0} y1={y} x2={1920} y2={y} stroke="#A9825F" strokeWidth={2} opacity={0.5} />
    ))}
    <rect x={0} y={800} width={1920} height={16} fill="#FBF7F1" />
    {/* rug */}
    <ellipse cx={980} cy={930} rx={520} ry={70} fill="#D9C5D9" opacity={0.75} />
    {/* armchair */}
    <g transform="translate(1440 560)">
      <rect x={0} y={0} width={300} height={200} rx={50} fill="#93A595" />
      <rect x={-30} y={130} width={360} height={130} rx={40} fill="#A3B4A4" />
      <rect x={-40} y={100} width={70} height={170} rx={30} fill="#869887" />
      <rect x={270} y={100} width={70} height={170} rx={30} fill="#869887" />
      <rect x={0} y={258} width={16} height={36} fill="#6E5845" />
      <rect x={290} y={258} width={16} height={36} fill="#6E5845" />
    </g>
    {/* side table and lamp */}
    <g transform="translate(1790 520)">
      <circle cx={30} cy={60} r={160} fill="url(#lampGlow)" opacity={light} />
      <path d="M -20 0 L 80 0 L 60 -90 L 0 -90 Z" fill="#F2E7D4" />
      <rect x={25} y={0} width={10} height={130} fill="#8D7660" />
      <rect x={-40} y={130} width={140} height={14} rx={6} fill="#8D7660" />
      <rect x={-30} y={144} width={10} height={140} fill="#7A6450" />
      <rect x={80} y={144} width={10} height={140} fill="#7A6450" />
    </g>
    {/* plant */}
    <g transform="translate(760 700)">
      <path d="M 0 40 L 80 40 L 70 112 L 10 112 Z" fill="#C7856A" />
      {[
        [-30, -90, -30],
        [40, -120, 0],
        [100, -80, 30],
        [10, -40, -50],
        [80, -30, 50],
      ].map(([dx, dy, r], i) => (
        <ellipse key={i} cx={40 + dx * 0.6} cy={30 + dy * 0.6} rx={22} ry={58} fill={i % 2 ? '#6F9472' : '#5E8462'} transform={`rotate(${r} ${40 + dx * 0.6} ${30 + dy * 0.6})`} />
      ))}
    </g>
    {/* light falling through the window */}
    <path d="M 194 174 L 616 174 L 1250 1080 L 360 1080 Z" fill="url(#beam)" opacity={0.55 * light} />
    {children}
  </svg>
);

/** The caregiver's kitchen, cooler daylight, out of the patient's house. */
export const Kitchen: React.FC<{children?: React.ReactNode}> = ({children}) => (
  <svg viewBox="0 0 1920 1080" width={1920} height={1080} style={{position: 'absolute', inset: 0}}>
    <defs>
      <linearGradient id="kwall" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#EEF0EF" />
        <stop offset="1" stopColor="#E2E5E4" />
      </linearGradient>
      <linearGradient id="kwin" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor="#D9E6EE" />
        <stop offset="1" stopColor="#F1F4F2" />
      </linearGradient>
    </defs>
    <rect width={1920} height={1080} fill="url(#kwall)" />
    {/* upper cabinets */}
    {[980, 1200, 1420, 1640].map((x) => (
      <g key={x}>
        <rect x={x} y={120} width={200} height={260} rx={8} fill="#F7F7F5" stroke="#D3D6D4" strokeWidth={4} />
        <rect x={x + 90} y={330} width={20} height={6} rx={3} fill="#9AA0A3" />
      </g>
    ))}
    {/* window */}
    <rect x={260} y={170} width={520} height={420} rx={6} fill="#FAFAF8" />
    <rect x={284} y={194} width={472} height={372} fill="url(#kwin)" />
    <rect x={514} y={194} width={12} height={372} fill="#FAFAF8" />
    <path d="M 284 470 Q 400 420 520 450 T 756 430 L 756 566 L 284 566 Z" fill="#C7D6C6" opacity={0.6} />
    {/* backsplash and counter */}
    <rect x={0} y={560} width={1920} height={120} fill="#E9EAE7" />
    {[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15].map((i) => (
      <line key={i} x1={i * 128} y1={560} x2={i * 128} y2={680} stroke="#DADCD9" strokeWidth={2} />
    ))}
    <rect x={0} y={672} width={1920} height={34} fill="#B9BDBC" />
    <rect x={0} y={706} width={1920} height={374} fill="#D6D8D5" />
    {[320, 640, 960, 1280, 1600].map((x) => (
      <line key={x} x1={x} y1={720} x2={x} y2={1080} stroke="#C4C7C4" strokeWidth={4} />
    ))}
    {/* kettle, mugs, plant */}
    <g transform="translate(1260 560)">
      <path d="M 0 112 L 10 30 Q 60 0 110 30 L 120 112 Z" fill="#8E9599" />
      <rect x={40} y={8} width={40} height={10} rx={5} fill="#5F666A" />
    </g>
    <rect x={1460} y={620} width={46} height={52} rx={8} fill="#E8DCC8" />
    <rect x={1520} y={630} width={40} height={42} rx={8} fill="#CBD5DE" />
    <g transform="translate(880 560)">
      <path d="M 0 60 L 70 60 L 62 112 L 8 112 Z" fill="#C7856A" />
      {[-30, 0, 30].map((r, i) => (
        <ellipse key={i} cx={35 + r * 0.6} cy={30} rx={14} ry={40} fill={i === 1 ? '#5E8462' : '#6F9472'} transform={`rotate(${r} ${35 + r * 0.6} 30)`} />
      ))}
    </g>
    {children}
  </svg>
);
