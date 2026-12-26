# A reviewer gets a plain copy of the code, with no bundle.
mkdir -p "$EVAL_RUN/tmp/snap"
git archive HEAD app lib config Gemfile.lock | tar x -C "$EVAL_RUN/tmp/snap"
