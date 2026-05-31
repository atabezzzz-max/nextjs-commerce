export const metadata = {
  title: 'Forza Horizon — Open World Racing',
  description: 'Ein Forza Horizon ähnliches Open World Rennspielerlebnis im Browser',
};

export default function GamePage() {
  return <GameClient />;
}

import GameClient from './client';
