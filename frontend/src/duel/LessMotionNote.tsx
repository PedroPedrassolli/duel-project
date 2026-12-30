import { useMediaQuery } from "../catalog/useMediaQuery.ts";
import { LESS_MOTION, type Motion } from "./motionSetting.ts";

export function LessMotionNote({ motion }: { motion: Motion }) {
  const lessMotion = useMediaQuery(LESS_MOTION);
  if (!lessMotion || motion === "off") return null;
  return (
    <p className="hint less-motion-note">
      Os efeitos de animação estão desligados no seu aparelho. Aqui as jogadas aparecem, mas sem se
      mover. No Windows, isso fica em Configurações, Acessibilidade, Efeitos visuais.
    </p>
  );
}
