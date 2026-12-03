---
name: check-my-schedule
description: Check a Wentworth (WIT) student's own class schedule for one term with the WIT Calendar tools. Use it when a student asks if their schedule has a problem, if two classes overlap, if a lab is missing, if they forgot a corequisite, or if their final exams fall on the same day. It finds time conflicts, missing lecture and lab pairs, missing corequisites, and final exam clashes, and it changes nothing.
---

# Check my schedule

Check the class schedule of a Wentworth Institute of Technology student for one term. Use the WIT Calendar tools in the steps below.

## The term

If the student names a term, call `list_terms` to get its term_uid. If the student does not name one, call `list_terms`, then call `my_courses` with next_term_uid. If the student has no courses in that term, use current_term_uid. Tell the student which term you checked.

## Steps

Do these steps in this order:

1. Call `my_courses` with the term_uid. If the list is empty, tell the student that WIT Calendar has no courses for them in that term, and that they must process the term in the WIT Calendar extension. Then stop.
2. Call `check_schedule` with the term_uid and the CRN of every course from `my_courses`, labs included.
3. Report each time conflict, each lecture or lab that is missing its linked pair, and each course that is in the schedule two times. For a missing pair, call `search_sections` to find the sections that complete it. Call `check_schedule` again with them before you suggest one.
4. For each course, call `get_course` with the code. If a corequisite is not in the schedule and is not in `my_course_history`, tell the student.
5. Call `my_finals` with the term_uid. Report two exams at the same time, and days with more than two exams. If the list is empty, the finals schedule can be not published yet: the advisory says when WIT Calendar last read it.

## The answer

Give the totals from `check_schedule`: credits, days on campus, earliest start, and latest end. If you find no problem, say so. Do not change the schedule: suggest changes only.

## Rules

- Do not guess a fact that the tools do not give you, such as a course the student took, a grade, their program, or a preference. Ask the student for it, then continue. When you have more than one question, ask them all at one time.
- If a tool answers that a permission is missing, tell the student how to add it. Then continue with the tools that work, and say what you could not check.
- Banner can block a registration: a full section, a missing prerequisite or corequisite, a major, program, or class year restriction, a time conflict, a section that needs instructor or department approval, or more credits than the term maximum. The student can ask for an override of the block from the dean's office of the school that offers the course. If a full section has a waitlist (the section result shows it), the student can join the waitlist first. An override is not certain, so make plans that do not need one. Offer one option that needs an override only when no plan without one works, or when the student is stuck or worried. For that option, name the override and the course, and for a time conflict give the minutes of overlap.
- WIT Calendar is not an official Wentworth service, and its data can be out of date. At the end, tell the student to confirm any change with their program director and academic advisor before they register, drop a course, or change their plan.
