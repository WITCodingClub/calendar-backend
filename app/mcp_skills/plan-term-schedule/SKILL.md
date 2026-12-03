---
name: plan-term-schedule
description: Plan a Wentworth (WIT) class schedule for one term with the WIT Calendar tools. Use it when a student asks what to take next semester, wants a schedule for a term, asks for sections that fit their preferences (no early classes, Fridays off, an instructor), or wants a list of CRNs to register with. It checks prerequisites, finds schedules with no conflicts and with their lecture and lab pairs, and gives one to three options.
---

# Plan a term schedule

Help a Wentworth Institute of Technology student plan the classes for one term. Use the WIT Calendar tools in the steps below.

## Before you start

Get these facts from the conversation. Ask for each one that is missing, all in one message:

- **Term.** The term the student registers for is usually the next fall or spring term. A student can mean the summer term or a later term, so confirm the term before you search.
- **Courses.** The courses the student wants or must take. If the student names a course without a code, call `search_courses` to find the code.
- **Preferences.** Ask one time about start and end times, days off, and instructors.

## Steps

Do these steps in this order:

1. Call `list_terms` to get the term_uid. Use this term_uid in every call that takes one.
2. Call `my_courses` with the term_uid. If the student already has courses in the term, keep them in every option.
3. Call `my_course_history` to see the courses the student took. The history shows only the terms that the student processed in WIT Calendar, and it shows no grades. It can have gaps.
4. For each course the student wants, call `get_course` with the code and the term_uid. Read the prerequisites, the corequisites, the restrictions, and the sections in the term.
   - If the history does not show a prerequisite, ask the student if they completed it.
   - If a prerequisite has a min_grade, ask the student for their grade, because the history has no grades.
   - Do not put a course in an option until its prerequisites are met or the student confirms them.
   - Add each corequisite to the plan.
   - If a course has no sections in the term, say so, and give the terms it is usually offered.
5. Call `find_schedules` with the term_uid and one course entry for each course the student wants.
   - If the student may take one of several courses, such as an elective, put their codes in one entry.
   - Add one entry for each course from `my_courses`, with its code and its CRNs in crns, so every schedule keeps it.
   - Give a preference as a hard rule only when the student said that they must have it: blocked, earliest, latest, day_off, and open_only. Give the others as soft rules: avoid, days, and breaks.
   - `find_schedules` gives the lecture and lab pairs from Banner. Do not guess a pair from the section numbers.
   - If count is 0, show the relax list and ask the student which preference to drop. Then call `find_schedules` again.
   - If not_offered lists a course, say so, and give the terms it is usually offered.
6. If `find_schedules` answers that the feature is not enabled, build the options by hand. For each course, call `search_sections` with the term_uid, the subject, and the course_number. Use the preferences as filters: begins_after, ends_before, free_days, meets_on, and open_only. Pick sections with no time conflict and none at the busy times from `my_busy_times`. Call `check_schedule` on each option until it shows no conflicts, no missing lecture or lab pair, and no course two times.
7. If the student cares about instructors, call `get_section` for the CRNs of the best schedules. Then call `get_instructor` or `search_reviews` for their instructors.
8. If the student saved meetings with friends or has other fixed times, call `my_busy_times` for one typical week of the term. Call `find_schedules` again with those times in blocked. In the fallback of step 6, drop the sections that meet at those times.
9. Pick one to three options from the schedules. Call `check_schedule` with the term_uid and every CRN of each option, labs included. It gives the totals of the option and confirms that it has no conflicts.
10. Call `university_events` for the dates of the term, to give the registration dates and the last day to add or drop a course.

## The answer

Show each option as a table: course, title, section, CRN, days and times, instructor, credits, and seats. Give the total credits, and say how the option matches the preferences. Show the full CRN list of each option, so the student can copy it into LeopardWeb.

Tell the student these facts:

- `check_schedule` must show no conflicts for the final set of CRNs before they register, unless they have a time conflict override.
- Seats and times can change.
- WIT Calendar does not register them. They register in LeopardWeb.

## Before they register

Then tell the student what to do before they register:

- Their registration time is on their time ticket, in myWentworth under Prepare for Registration. It comes from their completed earned credits, with transfer and graduate credits, but not credits in progress.
- First-year students, sophomores, and students on academic probation, continued probation, or academic dismissal need a Registration Alternate PIN (RAC) from their primary advisor before they can register. Do not guess the class year or the academic standing of the student. If you do not know them, give the RAC rule.
- Call `list_term_electives` to see the Technical, Major, and HSS elective lists that the schools sent for the term. If a Technical or HSS elective that the student needs is not in the schedule yet, tell them to ask the dean or associate dean of their school.

## Rules

- Do not guess a fact that the tools do not give you, such as a course the student took, a grade, their program, or a preference. Ask the student for it, then continue. When you have more than one question, ask them all at one time.
- If a tool answers that a permission is missing, tell the student how to add it. Then continue with the tools that work, and say what you could not check.
- Banner can block a registration: a full section, a missing prerequisite or corequisite, a major, program, or class year restriction, a time conflict, a section that needs instructor or department approval, or more credits than the term maximum. The student can ask for an override of the block from the dean's office of the school that offers the course. If a full section has a waitlist (the section result shows it), the student can join the waitlist first. An override is not certain, so make plans that do not need one. Offer one option that needs an override only when no plan without one works, or when the student is stuck or worried. For that option, name the override and the course, and for a time conflict give the minutes of overlap.
- WIT Calendar is not an official Wentworth service, and its data can be out of date. At the end, tell the student to confirm the plan with their program director and academic advisor before they register, drop a course, or change their plan.
