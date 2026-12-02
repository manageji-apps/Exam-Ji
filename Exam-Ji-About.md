![Exam Ji logo](Exam-Ji-logo.png)

# Exam Ji

**Examination Management System**

Plans examinations, generates hall tickets, records marks and publishes results.

Exam Ji runs on **Android phones** and **Windows PCs**, keeps working **without internet**, and shares your organisation's data safely between everyone who uses it.

---

## Who is it for?

Everyone in your organisation gets a role, and sees only what that role needs.

| Role | What they can do |
|---|---|
| **Organisation Admin** | Everything: exams, candidates, seating, marks, results, users and reports. |
| **Exam Controller** | Schedules exams, issues hall tickets, moderates marks, handles revaluation and publishes results. |
| **Invigilator** | Sees seating and duty roster; marks candidates absent or reports malpractice. |
| **Evaluator / Teacher** | Enters marks for the exams assigned; sets questions for the question bank. |
| **Student** | Own hall ticket, published result and revaluation requests. |

---

## What you can manage

Exam Ji has 7 main areas:

- **Exam schedule**
- **Candidates**
- **Hall tickets and seating**
- **Invigilation roster**
- **Marks and results**
- **Revaluation requests**
- **Question bank**

### Exam schedule

**You record:** Exam, Class / programme, Subject, Date, Start time, Venue, Maximum marks, Pass marks, Marks to be entered by, Status.
- **Status:** Scheduled / Held / Published / Cancelled
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** hall tickets and seating, invigilation duty, marks, on the same screen.
- **One-tap actions:** “Mark as held”, “Publish results”. Available to: Organisation Admin, Exam Controller.

### Candidates

**You record:** Roll number, Name, Class / programme, Mobile (student logs in with this), Exam fee.
- **Exam fee:** Paid / Pending
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** hall tickets, marks, on the same screen.

### Hall tickets and seating

**You record:** Exam, Candidate, Room, Seat number.
- **Linked to:** exam, candidate, so you pick them from a list instead of retyping.
- **Numbered automatically:** HTK-yyyy-nnn.

### Invigilation roster

**You record:** Exam, Room, Invigilator, Invigilator mobile.
- **Linked to:** exam, so you pick them from a list instead of retyping.

### Marks and results

**You record:** Exam, Candidate, Attendance, Marks, Percentage, Grade, Result, Rank, Remarks.
- **Attendance:** Present / Absent / Malpractice
- **Linked to:** exam, candidate, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Revaluation requests

**You record:** Marks entry, Reason, Requested on, Marks after revaluation, Status.
- **Status:** Requested / Accepted / Rejected / Done
- **Linked to:** marks entry, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap actions:** “Accept”, “Reject”. Available to: Organisation Admin, Exam Controller.

### Question bank

**You record:** Subject, Topic, Difficulty, Marks, Question, Answer / key.
- **Difficulty:** Easy / Medium / Hard

### Highlights

Beyond simple record keeping, Exam Ji includes:

- Exam schedule with marks-entry deadline alerts, candidates and hall tickets (fee must be paid.
- Duplicate seat refused), invigilation roster without time clashes, marks entry with grade / pass-fail / rank, results visible to students only after publication, revaluation requests, question bank.

---

## Alerts that tell you what needs attention

Rows are colour-coded, and an alerts screen lists everything that needs attention. It is worked out on your own device, so it works offline too.

- 🔴 **Light red**: Overdue. Marks entry or result publication date passed.
- 🟠 **Orange**: Upcoming. Exam or deadline within the alert period.
- 🟢 **Green**: Completed. Marks entered and published.

---

## Dashboard, search and reports

- **Dashboard:** the figures that matter at a glance, items that need attention, and shortcuts to every area.
- **Search:** one search box across everything you are allowed to see.
- **8 ready-made reports:**

  - Exam schedule
  - Marks entry status
  - Result analysis
  - Pass percentage
  - Subject-wise performance
  - Seating plan
  - Invigilation roster
  - Revaluation requests

  Choose a report and a period, view it on screen, or download it as **Excel, PDF or CSV**.

---

## Who can see and change what

*Edit* means the role can add and change records; *View* means read-only.

| Module | Organisation Admin | Exam Controller | Invigilator | Evaluator / Teacher | Student |
|---|---|---|---|---|---|
| Exam schedule | Edit | Edit | View | View | View |
| Candidates | Edit | Edit | View | View | View |
| Hall tickets and seating | Edit | Edit | View | View | View |
| Invigilation roster | Edit | Edit | View | View | – |
| Marks and results | Edit | Edit | Edit | Edit | View |
| Revaluation requests | Edit | Edit | View | View | Edit |
| Question bank | Edit | Edit | – | Edit | – |

People can be assigned to specific centres, and then see only the records of the centres they belong to. This is checked on the device **and again** in the organisation's shared sheet, so hiding a screen is never the only protection.

---

## Works without internet

Every phone and PC keeps its own copy of your data. You can add and change records anywhere, with or without a connection. When the internet is available, the app shares changes with your organisation's **own Google Sheet**, which holds the shared copy. There is no other server and no subscription server to depend on.

If two people change the same record at the same time, the app shows both versions **side by side** and lets you choose which to keep. Nothing is overwritten silently.

---

## Signing in (no passwords to remember)

1. **The administrator sets up the organisation once.** Choose *I am the admin*, enter your mobile number, name and organisation name, and connect the organisation's own Google Sheet by pasting a small script (an in-app guide walks you through it, with a *Copy script* button). The organisation is created and an **invite code** is shown.
2. **Each team member asks for access.** Choose *I am a user*, enter your mobile number, name and the invite code, and tap *Request access*.
3. **The administrator approves** the request under *Users & roles* and gives the person one or more roles.
4. From then on the app **opens straight in**. Each approved device keeps its own secret key; the shared sheet stores only a fingerprint of it.

The administrator can approve or reject requests, change roles, disable a person who has left, sign everyone out of every device, and recover the organisation on a new phone or PC with the admin key.

---

## Backup, history and your data

- **Password-protected backups:** create an encrypted backup of everything on your device, store it wherever you like, and check that it can be restored.
- **Change history:** an audit log records who changed what, and when.
- **Your own logo and organisation name:** the administrator can set them in the app.
- **Your data is yours:** it lives on your devices and in your own Google Sheet.

---

## Where things stand today

The **Android app** and the **Windows app** are both built (27 Nov 2026) and have passed our automated checks of the screens, forms, reports and business rules, and of the permission rules in the shared sheet.

**What this means for you**

- The Android app is a ready-to-install file and the Windows app is a ready-to-run folder. Neither is in the Google Play Store or the Microsoft Store yet.
- We have not yet tried them on real devices in the field. If you would like to pilot it with your team, contact us.

**Not included yet**

- Printed hall ticket / report card
- Question paper generation

---

## Frequently asked questions

**Do we need internet to use Exam Ji?**  
No. Everything works offline. Internet is only needed to share changes between devices.

**Where is our data stored?**  
On each device, and in a Google Sheet that belongs to your organisation. We do not keep your data on our servers.

**Can several people use it at once?**  
Yes. Each person is approved by the administrator and given a role. Changes are shared when devices connect.

**What if someone leaves the organisation?**  
The administrator disables the account, and can sign that person out of every device.

**We have more than one centre. Can each see its own records?**  
Yes. Assign people to a centre and they see only that centre's records.

**Can I take my data out?**  
Yes. Every report can be downloaded as Excel, PDF or CSV, and encrypted backups can be created at any time.

**Is there an iPhone version?**  
Not yet. Today there are Android and Windows apps.
