import from ..core.models { SessionView, PracticeFeedback as AnswerFeedback }
import from "./practice-diff.js" { changedWords }
import from "./practice-exercises.jsx" { PracticeExercises }
import from "./tutor-mark.jsx" { TutorMark }
import from ..endpoints { conversation_feedback, check_practice_answer }

def:pub CoachingPanel(session: SessionView, section: str, practiceIndex: int, onPractice: Callable[[int], None]) -> JsxElement {
    has current: SessionView = session, busy: bool = False, error: str = "";
    async def load() -> None {
        busy = True; error = "";

        try { current = await conversation_feedback(session.id); }
        except Exception { error = "Could not generate feedback. Your transcript is saved. Please try again."; }
        finally { busy = False; }
    }
    async def checkAnswer(index: int, answer: str) -> AnswerFeedback {
        return await check_practice_answer(session.id, index, answer);
    }
    can with entry {

        if current.coaching is None and any(turn.speaker == "learner" for turn in session.turns) { load(); }
    }
    <section aria-label="Conversation recap" aria-busy={busy}>
        <div className="card coaching-card">
            <h2>{"What to practice" if section == "practice" else "Summary"}</h2>
            {busy and <p role="status">Preparing your summary and practice suggestions…</p>}
            {error and <div role="alert"><p>{error}</p><button className="button button-secondary" disabled={busy} onClick={lambda { load(); }}>Retry feedback</button></div>}
            {not any(turn.speaker == "learner" for turn in session.turns) and <p>Add a turn as Me in your next conversation to receive personalized feedback.</p>}
            {current.coaching is not None and <div>
                <div hidden={section != "overview"}><p className="recap-summary">{current.coaching.summary}</p>
                {len(current.coaching.priorities) > 0 and <div className="recap-block"><h3>To work on</h3><ol className="recap-marks">{[<li key={str(index)}>
                    <p className="recap-mark-title">{priority.title}</p>
                    <TutorMark original={priority.quote} suggestion={priority.suggestion} kind={priority.kind}/>
                    <p className="recap-mark-why">{priority.explanation}</p>
                    <button type="button" className="button button-primary recap-practice" onClick={lambda { onPractice(index); }}>Practice this phrase <span aria-hidden="true">→</span></button>
                </li> for (index, priority) in enumerate(current.coaching.priorities)]}</ol></div>}
                {len(current.coaching.strengths) > 0 and <div className="recap-block"><h3>What went well</h3><ul className="recap-strengths">{[<li key={strength}>{strength}</li> for strength in current.coaching.strengths]}</ul></div>}
                </div>
                <div hidden={section != "practice"}>
                {len(current.coaching.priorities) == 0 and <p>No specific corrections were identified in this transcript.</p>}
                {section == "practice" and len(current.coaching.priorities) > 0 and <PracticeExercises initialIndex={practiceIndex} priorities={current.coaching.priorities} language={session.target_language} onCheck={checkAnswer} compareWords={changedWords}/>}
                </div>
            </div>}
        </div>
        {current.coaching is not None and <p className="coaching-footnote">Based on the saved transcript. Speech recognition can make mistakes.</p>}
    </section>
}
