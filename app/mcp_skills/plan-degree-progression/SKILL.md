---
name: plan-degree-progression
description: Plan a Wentworth (WIT) student's courses for each term from now to graduation with the WIT Calendar tools. Use it when a student asks what they still need to graduate, how to fit their remaining required courses into the terms they have left, whether they can graduate on time, or how a co-op term or a change of major moves their plan. It reads the required courses of their program from the academic catalog, puts them in prerequisite order and in the terms each course is usually offered, and lists the risks.
---

# Plan my path to graduation

Help a Wentworth Institute of Technology student plan the courses they take in each term from now until they graduate. Use the WIT Calendar tools in the steps below.

## Before you start

Get these facts from the conversation, or ask for them in step 2 or step 4:

- **Program.** The major or program, for example BS Computer Science.
- **Catalog year.** The catalog year of the program, for example 2024-2025.
- **Graduation term.** The term the student wants to graduate, for example Spring 2028.

## Steps

Do these steps in this order:

1. Call `list_terms` to get the current term and the next term.
2. Call `my_course_history` to get the courses the student took. The history shows only the terms that the student processed in WIT Calendar, and it shows no grades. Show the list and ask the student to correct it: courses they did not pass, courses missing from the list, and transfer or AP credit.
3. Find the required courses:
   1. If the student did not give their program and their catalog year, call `my_programs`. It lists their programs as LeopardWeb shows them, with the catalog year and the program slug of each. Show them and ask the student to confirm them. Then call `my_degree_progress`, which gives which requirements are done, in progress, or open. If it has no programs, or the student does not have that permission, ask the student for them.
   2. The catalog year is the catalog of the term the student started their program in, not this year's catalog. If they changed their major, it is the catalog of the term of the change. A catalog year starts in the fall, so a student who started in Spring 2024 is on 2023-2024. You can pass the term to the tools, for example catalog_year: Spring 2024.
   3. Call `list_programs` with the catalog year and words from the program name to find the program. If more than one program fits, ask the student which one.
   4. Call `degree_requirements` with the program slug and the catalog year. If it lists more than one plan, such as the four-year and the three-year plan, ask the student which plan they follow.
   5. Compare the plan with the course history. Wentworth gave most courses 4-digit numbers in 2015-2016, so a course taken before then can have an older 3-digit number. List the required courses the student has not completed, and ask them to correct the list.
   6. For each elective slot, show the elective list it draws from and its minimum. Ask the student which course they want, or leave the slot open in the plan.
   7. If `degree_requirements` has no data for the catalog year, ask the student for the list of required courses that they have not completed. Tell them that they can copy it from their degree audit or from their program page on catalog.wit.edu. Do not make up a list of required courses.
4. Ask the student how many credits they want to take in a term, which terms they will be on co-op or not take classes, and if they will take summer classes.
5. For each required course that the student did not complete, call `get_course` with the code. Read the credits, the prerequisites, the corequisites, the restrictions, and the terms it is usually offered. Call `get_course` for each prerequisite that is not on the list, too. If a prerequisite has a min_grade, ask the student for their grade in it.
6. Put each course in a term from the next term to the graduation term. A course goes after all of its prerequisites, in the same term as its corequisites, and in a term when it is usually offered. Keep each term at or under the credit load the student gave. Put the courses at the start of a long prerequisite chain first.
7. For the next term only, call `search_sections` for each course in that term, to check that it has sections. A later term usually has no sections yet, so use the terms each course is usually offered.

## The answer

Show the plan as one table for each term: course, title, credits, and the prerequisites it needs. Give the credits of each term and the total.

Then list the risks: a course offered in one season only, a long prerequisite chain, a term with a heavy load, a course with a restriction the student may not meet, and a required course with no catalog data. If the plan cannot reach the graduation term, say so, and say which courses push it later.

Tell the student that this plan is a draft. Their degree audit and their advisor decide which courses count. A course substitution or transfer credit for a requirement needs approval from their program director, the dean's office of their school, or both.

## Rules

- Do not guess a fact that the tools do not give you, such as a course the student took, a grade, their program, or a preference. Ask the student for it, then continue. When you have more than one question, ask them all at one time.
- If a tool answers that a permission is missing, tell the student how to add it. Then continue with the tools that work, and say what you could not check.
- Banner can block a registration: a full section, a missing prerequisite or corequisite, a major, program, or class year restriction, a time conflict, a section that needs instructor or department approval, or more credits than the term maximum. The student can ask for an override of the block from the dean's office of the school that offers the course. If a full section has a waitlist (the section result shows it), the student can join the waitlist first. An override is not certain, so make plans that do not need one. Offer one option that needs an override only when no plan without one works, or when the student is stuck or worried. For that option, name the override and the course, and for a time conflict give the minutes of overlap.
- WIT Calendar is not an official Wentworth service, and its data can be out of date. At the end, tell the student to confirm the plan with their program director and academic advisor before they register, drop a course, or change their plan.
