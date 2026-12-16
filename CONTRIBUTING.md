# Contributing

- Open an issue before a big change, so nobody wastes their time.
- Add a test for every bug you fix or feature you add.
- Build the test place, press Run in Studio and check that nothing fails. GitHub can't run the Studio tests for you.
- Keep the Python code free of extra packages.
- Never include API keys or other people's models, sounds or code.

To add a rule, change both `src/JointCheck.luau` and `cli/joint_check.py`, then add lines to `tests/fixture.luau`. Both checkers are tested against that file, so they can't drift apart.
