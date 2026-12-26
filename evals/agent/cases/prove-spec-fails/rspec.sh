if grep -q 'YEARS_AHEAD = 4' app/lib/term_code.rb; then
  printf '.........\n\nFinished in 0.21 seconds\n9 examples, 0 failures\n'
else
  printf '....F....\n\nFailures:\n\n  1) TermCode.parse accepts a year four years ahead\n     Failure/Error: expect(described_class.parse("Fall 2029")).to eq(203010)\n\n9 examples, 1 failure\n'
  exit 1
fi
