import { Link } from "react-router";
import "./lessons.css";
import { CardImage } from "../catalog/CardImage.tsx";
import { LoadError } from "../LoadError.tsx";
import { ERAS } from "../eras/eras.ts";
import { useLessons, type LessonSummary } from "./api.ts";

const TRAILS = [
  {
    id: "basico",
    name: "O básico",
    text: "Turno, dano, magias, armadilhas e corrente.",
    art: 46986414,
  },
  ...ERAS.map((era, index) => ({
    id: era.id,
    name: era.name,
    text: ["Fusão e Ritual.", "Sincro.", "Xyz.", "Pêndulo."][index] ?? "",
    art: [35809262, 44508094, 1084013237, 1016178681][index] ?? 0,
  })),
];

export function LessonsPage() {
  const lessons = useLessons();
  const all = lessons.data ?? [];
  const next = all.find((lesson) => !lesson.done);
  const done = all.filter((lesson) => lesson.done).length;
  return (
    <main className="page lessons-page">
      <h1>Aprender</h1>
      <p className="lead">
        Lições curtas na mesa de verdade. Cada uma ensina uma coisa e termina com a sua vitória.
      </p>
      <LoadError what="as lições" query={lessons} />
      {next && (
        <p className="lessons-next">
          <Link className="cta" to={`/aprender/${next.id}`}>
            {done === 0 ? "Começar" : "Continuar"}: {next.name}
          </Link>
          <span className="muted">
            {done} de {all.length} concluídas
          </span>
        </p>
      )}
      <div className="lesson-trails">
        {TRAILS.map((trail) => (
          <Trail
            key={trail.id}
            trail={trail}
            next={next?.id}
            lessons={all.filter((lesson) => lesson.trail === trail.id)}
          />
        ))}
      </div>
    </main>
  );
}

function Trail(props: { trail: (typeof TRAILS)[number]; lessons: LessonSummary[]; next?: string }) {
  const { trail, lessons } = props;
  if (lessons.length === 0) return null;
  return (
    <section
      className={`lesson-trail ${trail.id === "basico" ? "wide" : ""}`}
      aria-labelledby={`trilha-${trail.id}`}
    >
      <header>
        <span className="lesson-trail-art card-art" aria-hidden="true">
          <CardImage
            card={{ image: trail.art }}
            size="m"
            width={268}
            height={391}
            sizes="(width >= 60rem) 20rem, 100vw"
            ifMissing="nothing"
          />
        </span>
        <h2 id={`trilha-${trail.id}`}>{trail.name}</h2>
        <p>{trail.text}</p>
      </header>
      <ol>
        {lessons.map((lesson) => (
          <li key={lesson.id}>
            <Link
              to={`/aprender/${lesson.id}`}
              className={lesson.id === props.next ? "next" : undefined}
            >
              <strong>{lesson.name}</strong>
              <span>{lesson.summary}</span>
              {lesson.done && <span className="lesson-done">Concluída</span>}
            </Link>
          </li>
        ))}
      </ol>
    </section>
  );
}
