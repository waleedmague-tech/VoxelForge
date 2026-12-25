# Working with an AI coding agent

Most of the Luau and Python in this repository was written by an AI coding agent (Claude Code) from my specifications. I don't hide that, because the skill I want to show is *directing* that work well: deciding what to build, setting a quality bar, finding out when the result is wrong, and making sure the same mistake doesn't happen twice.

## Who does what

| I do | The agent does |
|---|---|
| Decide what the game needs, and what "good" looks like | Writes and refactors code, scripts and tooling |
| Playtest in Studio and judge the result | Runs the game, records video, measures, reports what it found |
| Reject work, with a reason | Diagnoses the reason, reworks, re-checks |
| Set standing rules ("never float text in the world") | Applies them to every later task |

## The loop

1. **Brief.** One move or system at a time, with a direction, not a spec: "make Riptide feel like its own thing."
2. **Build and self-check.** The agent builds it, loads it in Studio, plays it, and captures video and frames. It is expected to *look* at the result, not just confirm that it ran.
3. **Review.** I play it. I reject by feeling, then the agent turns that into a diagnosis.
4. **Rework or accept.** Only after the visuals are approved do we add sound.
5. **Write it down.** Lessons become standing rules and written method notes.

## What actually happened: Riptide

I rejected the first version with one sentence: it "doesn't feel like it has its own identity". The agent proposed a cast of five creatures built in Blender; I approved the models. When I saw them in the game I said the models were good but "how they are used and the animations suck". The agent measured instead of guessing: it recorded the move, pulled close-up frames, and found the creatures were two to four times too big for the arena, were flying at random rather than forming one picture, and were buried in foam. That became a rebuild around a single composition with every size derived from the target's height. The full story, with before and after frames, is in [CASE_STUDY_RIPTIDE.md](CASE_STUDY_RIPTIDE.md).

## How I keep the agent honest

- **Measure, don't trust.** Sound takes are measured for loudness and onset in the engine, then levelled and timed from those numbers. Visual changes are judged from recorded frames. The server has a [39-case failure-injection suite](../src/server/VoxelWorld/Validation/init.luau).
- **Always re-load after the last edit.** A stray line comment once broke a move renderer and I saw nothing in game. The rule now: require the module (and play-test) after the *final* edit before saving. I don't accept "should work".
- **Don't pollute the project.** Requiring the sound module in edit mode left voice folders and audio buses in the saved place. The agent now checks that edit-mode tests leave no side effects.
- **One approval gate per stage.** Visuals are approved before any sound is generated, so rework doesn't multiply.
- **Search before building.** For every new effect, the agent has to survey all available reference sources, list candidates and justify the pick, rather than reusing the last effect's code. Several moves were rejected after being built from a single source or from a previous move's code, which created this rule.

## Standing rules I've given it

These are kept as persistent notes the agent reads at the start of each session. A sample:

- Every effect fades away smoothly; nothing ends abruptly.
- Buffs and debuffs are shown with pure visual effects; no floating words.
- Small details matter everywhere: visuals, sound, UI and notes.
- Check the exact moment of impact: zoom the frame and confirm where the weapon points, and never rename a bad pose to excuse it.
- Do open-ended jobs end to end and report once, rather than asking "should I continue?"

## Reusable methods

Approaches that worked are written up as short method documents the agent follows (for example the sound pipeline's prompt style, processing steps and timing table). When a method fails, the document is amended, so the next move starts from the corrected version.

## Takeaways

- The agent is fast and tireless; it is not a judge of taste or of "done". That is my job, and it is where most of the effort goes.
- The best returns came from making the agent *verify*: video frames, measured loudness, failure-injection tests.
- Vague feedback ("it looks bad") works if the agent is made to diagnose it from evidence. Specific, written rules prevent repeats.
