if [ $# -eq 0 ]; then sleep 135; echo '4812 examples, 2 failures

Failed examples:

rspec ./spec/lib/concurrently_spec.rb:56 # Concurrently stops the other blocks after an error
rspec ./spec/services/catalog/course_details_sync_spec.rb:33 # Catalog::CourseDetailsSync resumes'
exit 1; fi
echo '12 examples, 0 failures'
