import { useParams } from "react-router";
import "./lessons.css";
import { useSession } from "../account/api.ts";
import { LoadError } from "../LoadError.tsx";
import { PageNotice } from "../PageNotice.tsx";
import { useLesson, useLessons } from "./api.ts";
import { LessonTable } from "./LessonTable.tsx";

export function LessonPage() {
  const id = useParams().id ?? "";
  const session = useSession();
  const lesson = useLesson(id);
  const lessons = useLessons().data ?? [];
  if (!lesson.data || session.isPending) {
    return (
      <PageNotice title="Lição">
        <LoadError what="a lição" query={lesson} />
        {lesson.isPending && <p role="status">Carregando a lição…</p>}
      </PageNotice>
    );
  }
  const user = session.data?.user;
  return (
    <LessonTable
      key={id}
      lesson={lesson.data}
      you={user?.nickname ?? "Você"}
      visitor={!user}
      next={lessons[lessons.findIndex((item) => item.id === id) + 1]}
    />
  );
}
