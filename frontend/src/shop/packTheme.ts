const THEMES = 8;

export const packTheme = (position: number) => `pack-theme-${position % THEMES}`;
