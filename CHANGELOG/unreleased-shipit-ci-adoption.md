- CI and releases now run on shipit: the checks workflow runs the declared
  `lint` and `test` lanes, and the release is notes-only — the tag plus a
  gh-release carrying the rolled notes.
