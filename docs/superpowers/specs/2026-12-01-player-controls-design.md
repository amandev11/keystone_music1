# Player controls design

## Approved scope
Show the size slider for both Vinyl and Big vinyl, hidden for other players. Add Background choices Cover colours and Black for every player. Make all existing player choices available with Custom UI style. Persist preferences across restarts.

## Approach
Extend existing Appearance controls and SharedPreferences. Reuse vinylSize and its 0.8–1.15 range; 1.0 preserves current size. Add one shared background preference defaulting to cover colours. Black disables background particles; cover colours uses artwork-derived colours, including for Retro CD instead of fixed teal.

Custom already shares the global player selector. Verify all choices there instead of duplicating controls.

Alternatives: separate per-player size preferences or a duplicate Custom selector add unnecessary state. No new dependencies or state-management layer.

## Constraints
Preserve unrelated layouts, settings and comments. No commits or pushes requested. Verify persistence, slider visibility, resizing, Custom selection and backgrounds with tests and analysis. Report visual checks or tooling that cannot run.
