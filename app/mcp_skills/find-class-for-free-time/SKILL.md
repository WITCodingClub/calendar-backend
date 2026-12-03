---
name: find-class-for-free-time
description: Find Wentworth (WIT) sections that fit the free time in a student's schedule for one term, with the WIT Calendar tools. Use it when a student asks for a class they can add, a class on the days or at the times they are free, an elective that fits their schedule, or a class in a subject or on a topic that does not clash with their classes. It reads their busy times, searches sections in their free time, and checks each suggestion for conflicts.
---

# Find a class for my free time

Find a class that fits the free time of a Wentworth Institute of Technology student in one term. Use the WIT Calendar tools in the steps below.

## Before you start

Get these facts from the conversation:

- **Term.** Usually the next fall or spring term. A student can mean the summer term or a later term, so confirm the term before you search.
- **Subject.** A subject code, for example COMP or MATH, or any subject. If the student gives a subject name, call `list_subjects` to find its code.
- **Days and times.** The days and times the student is free. If the student does not say, use the free times in their schedule.

## Steps

Do these steps in this order:

1. Call `list_terms` to get the term_uid and the dates of the term.
2. Call `my_courses` with the term_uid to get the student's classes and their CRNs.
3. Call `my_busy_times` for one full week of the term, after the first week of classes. It gives the classes, the final exams, and the meetings the student saved with friends.
4. Find the times the student is free: the days and times they gave, less their busy times.
5. Call `search_sections` with the term_uid and the filters that match the free time: meets_on, free_days, begins_after, and ends_before. Add the subject if the student gave one. If they gave no subject, ask them what kind of class they want, or use q with semantic set to true for the topic they describe.
6. For the sections that fit, call `get_course` to check the prerequisites and restrictions against `my_course_history`. If the history does not show a prerequisite, ask the student if they completed it.
7. For each section you suggest, call `check_schedule` with the term_uid, the student's CRNs, and the new CRNs, labs included. Suggest a section only when `check_schedule` shows no conflict and no missing lecture or lab pair.

## The answer

Show up to five sections as a table: course, title, CRN, days and times, instructor, credits, and seats. Say which prerequisites the student must confirm.

## Rules

- Do not guess a fact that the tools do not give you, such as a course the student took, a grade, their program, or a preference. Ask the student for it, then continue. When you have more than one question, ask them all at one time.
- If a tool answers that a permission is missing, tell the student how to add it. Then continue with the tools that work, and say what you could not check.
- Banner can block a registration: a full section, a missing prerequisite or corequisite, a major, program, or class year restriction, a time conflict, a section that needs instructor or department approval, or more credits than the term maximum. The student can ask for an override of the block from the dean's office of the school that offers the course. If a full section has a waitlist (the section result shows it), the student can join the waitlist first. An override is not certain, so make plans that do not need one. Offer one option that needs an override only when no plan without one works, or when the student is stuck or worried. For that option, name the override and the course, and for a time conflict give the minutes of overlap.
- WIT Calendar is not an official Wentworth service, and its data can be out of date. At the end, tell the student to confirm the plan with their program director and academic advisor before they register, drop a course, or change their plan.
