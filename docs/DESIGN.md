# Underground Edition design

The player runs a movement. The interface borrows from an underground newspaper and the records in its back office. Let the screen answer the question the player came with. Who is free today? What will this order cost? What changed after the story ran?

## Visual language

Start with [JournalPalette and the shared controls](../upstream/lib/modern/journal_theme.dart). The [cover](../upstream/lib/modern/journal_title.dart), [dossier](../upstream/lib/modern/crew_dossier.dart), [ledger](../upstream/lib/modern/journal_ledger.dart) and [article](../upstream/lib/modern/article_view.dart) show how much the rhythm can vary. Treat the visual choices below as defaults. Break the pattern when it helps the player notice something, act faster or feel the weight of an event.

- Reserve Anton for mastheads, names and large headlines. Use ModernSans for actions, tables and explanations. Libre Baskerville carries long articles. Align money and counts with tabular figures. Keep text live and bundle fonts for offline play.
- Black ink and warm paper carry most of the page. Vermilion picks out the leading action or rule. Keep selection visible when focus moves. Pair changes in colour with a label, shape or position. A medical warning must still read as a warning beside a red button.
- Place related facts in columns with shared baselines. Use spacing and rules before adding another box. Reserve the largest artwork for a moment that merits it. Portraits identify people, maps locate places and the cover sets the tone. Leave tactical symbols, status and readable text unobscured.
- Give actions concrete verbs. Let the satire come from what actually happened in this campaign. A short empty state can say what will put the first item on the page. Delete copy that merely repeats the heading. Even with explanations hidden, keep costs, consequences, warnings and real keys visible.

## Review in context

Try the screen in the situation that motivated the change. For a roster, can you find someone free today in a crowded campaign? For a story, can you tell which of your decisions made the front page?

Check finished layouts in a running game at 1280×720 and at the [supported minimum](TESTING.md#supported-window-sizes) with enlarged text. For interaction changes, follow the affected action through cancellation and return. Can you tell where focus went and what stayed selected? When using [browser captures](TESTING.md#browser-regressions), inspect the final result.

## References

[Geoff Kaplan’s history of the radical press](https://press.uchicago.edu/ucp/books/book/chicago/P/bo6177974.html) and [the Chicago Seed covers](https://www.robertnewman.com/underground-newspapers-the-chicago-seed-part-1-1967-68/) informed the contrast between expressive covers and economical interiors. The [political graphics archive](https://www.docspopuli.org/articles/NewWorldComing.html) illustrates how a limited ink palette can carry a strong silhouette. The game uses its own artwork. See [asset sources](ASSETS.md).
