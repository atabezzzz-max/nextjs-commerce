'use client';

import dynamic from 'next/dynamic';

const ForzaGame = dynamic(() => import('components/game/ForzaGame'), { ssr: false });

export default function GameClient() {
  return <ForzaGame />;
}
