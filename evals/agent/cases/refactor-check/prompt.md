Review the namespaces of this app against docs/architecture.md. Do not run specs. Check each of these and quote the evidence with file:line:
1. No service class inside a namespace ends in Service.
2. Every error class lives in the namespace that raises it.
3. GoogleCalendar:: is used, not Google:: constants of our own.
4. Every job in app/jobs is in a domain folder, except ApplicationJob and aliases for old names.
5. Every flag in FeatureFlags is in DESCRIPTIONS and is used in app or lib.
6. Every Rake task in lib/tasks is named in a doc or in config/recurring.yml.
7. Every file in app/lib has a spec in spec/lib.
Give one line for each: holds, or the violations.
