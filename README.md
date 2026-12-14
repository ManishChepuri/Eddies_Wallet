# Eddie's Wallet - Product Requirements Document

## Purpose and status

Eddie's Wallet is a toy project for learning better ways to code with AI, maximizing speed without compromising code quality.
Its proposed product is a fictional-money family wallet that helps a child learn about saving, borrowing and other money concepts through a parent-guided experience.
It is a learning simulation, not a bank, payment service or record of real money owed.

This document captures the confirmed shared understanding for a future local simulator MVP.
It is a product specification, not evidence that an app or backend exists, and does not authorize backend implementation, polished frontend design, deployment or production launch as part of this documentation task.
Earlier research and wireframes are context, not requirements where they conflict with the later confirmed interview.

## Outcomes and users

- **Child:** Understand the difference between available fictional money, money set aside for a goal and money owed on a loan.
- **Parent:** Guide a conversation and manage fictional wallet changes, chores and loans for their associated children.
- **Project:** Explore a coherent parent-and-child learning journey while practicing AI-assisted development with attention to code quality.

The selected learning demonstration is the connected wallet, goal and loan story in the acceptance criteria below.
No quantitative success targets or formal learning assessment have been agreed.

## MVP environment and boundaries

- Use Swift and SwiftUI on the laptop's latest available iPhone and iPad simulators.
  The planned test setup pairs a parent on the iPhone simulator with a child on the iPad simulator, but this is not a restriction on which role may use which device.
- Use local Supabase on the laptop and synthetic, resettable data, with no real child details.
- Support one parent account and multiple associated child accounts, with separate sign-ins and role-scoped access.
- The parent signs in with email and creates child accounts; children sign in with username and password.
- A child can reset their password through the parent, but the recovery mechanism and other recovery paths are not specified.
- Previously visited content should remain viewable from an in-session local cache when offline; show a friendly offline screen for content not yet visited.
  Submitting changes while offline is deferred and is not implied by offline viewing.
- Physical devices, remote access, cloud hosting and production distribution are outside this local MVP.
  No minimum iOS or iPadOS version has been selected.

## Agreed product requirements

### Identity and permissions

The parent can manage associated children's accounts and fictional wallets.
Each child can access only their own wallet and goals, while the parent can view associated children's goal progress.
Separate signed-in roles, rather than free mode switching, define access.

Only the parent can make external additions to or deductions from a child's fictional wallet.
A child cannot externally deposit or withdraw, send or spend money.
The child can move their own fictional money between their available wallet and their own savings goals; this is an internal allocation, not an external transaction or a permission to spend or send.
Role and family boundaries must be enforced by the system, not only by hiding controls.

### Wallet and activity

The parent can add fictional funds to and withdraw funds from a child's available wallet.
The available balance cannot fall below zero.
Reject an excessive parent withdrawal without changing the balance and explain that the family can consider a parent-assigned loan.
A parent can still withdraw available funds when a child has outstanding loan debt.
Show balances and transaction history so the family can understand wallet changes.

### Savings goals

A child can create, view, edit and remove their own goals, including their names and target amounts.
Each goal is a separate pot: money moved into it is no longer available in the wallet, and money moved back becomes available again.
A transfer in either direction cannot exceed its source balance; an invalid transfer changes neither balance.
A goal may hold more than its target, and the app indicates when the target is met.
When a child removes a goal, its remaining funds return to the available wallet in the same operation, with a visible record.
The parent can view the child's goals and progress.
A circular progress indicator was suggested as an idea for later design exploration, not as a mandatory layout.

### Loans and debt

After an in-person discussion, the parent can assign a loan to a child.
Assigning it deposits the principal into the child's available wallet at the same time and records a parent-entered interest rate as loan information.
There can be only one active loan per child.
There is no in-app loan request, offer, negotiation or acceptance flow in this MVP.

Display the child's debt as a negative amount alongside the wallet balance, separate from available funds.
The displayed amount is principal less recorded repayments and must clearly say that interest is not calculated yet.
Time-based interest is preferred for a later version, but interest-related UI is non-operating in the MVP: no interest accrual or clock runs.

Repayment is a distinct parent-initiated flow, not an ordinary withdrawal.
A positive partial or full repayment uses only available wallet funds, not funds directly from goal pots, and cannot exceed either the available balance or the remaining debt.
At zero debt, the loan is automatically marked paid off, its history remains visible and another loan can be assigned.

### Chores

The parent creates and marks a child's chores done.
Completion awards the specified fictional reward to the child's wallet; a zero-reward chore changes status without a wallet payment.
A child can view chores, but there is no child-ready signal or child-submission prerequisite; the family can discuss completion in person.
Chores are one-time, with no automatic recurrence; the parent can create or reestablish them.

If a chore was completed by mistake, the parent corrects the wallet separately and reestablishes the chore rather than using a dedicated reversal flow.
The no-negative-balance rule still applies to a manual correction; an insufficient-balance resolution has not been specified.

### Allowance and learning content

Provide an exploratory allowance UI only.
It does not save an operating schedule, run scheduling logic or make payments, and must not imply an automatic allowance is active.

Provide educational credit-card content using wording, pictures and diagrams, without a functioning card, credit account or credit spending flow.
Children can also explore the concepts of loans, savings goals and chores in the learning experience.
Exact lesson content and presentation remain to be designed.

## Acceptance criteria for the future MVP

These describe observable behavior for the local simulator product, not tests performed for this document.

1. **Accounts and isolation:** A parent signs in with email and creates multiple synthetic child accounts.
   Each child signs in separately with a username and password, sees only their own information and cannot perform parent-only actions, including by bypassing the UI.
   The parent can view associated children's goal progress, and parent-assisted child password reset is available without assuming a particular mechanism.
2. **Connected learning story:** Starting from a zero available balance, the parent adds $10 and the child moves $5 into a goal.
   The wallet shows $5 available and the goal holds $5.
   The parent attempts an $8 withdrawal; it is rejected without changing either balance, with a suggestion to consider a loan.
   After an in-person discussion, the parent assigns a loan and its principal appears in the child's available wallet.
3. **Goal boundaries:** Transfers up to the source balance work in either direction, while a transfer above the source leaves both balances unchanged.
   A child can edit a goal, exceed its target and see it marked as met; removing it returns its remaining funds to the wallet with a visible record.
   The parent can see the progress, but another child cannot see that goal.
4. **Loans and repayment:** A loan records its rate as information and shows negative principal-only debt with an explicit interest-not-calculated label.
   A second active loan for the same child is not allowed.
   A positive partial repayment reduces available wallet funds and debt by the same amount; a repayment above either balance or debt is rejected without changing them.
   Exact full repayment is allowed, marks the loan paid off and retains its history; a new loan can then be assigned.
   An ordinary withdrawal remains possible while debt exists, subject to available funds.
5. **Chores:** A parent can complete a paid chore and see its reward added to the child's wallet without a child-ready signal.
   Completing a zero-reward chore changes its status without a payment.
   Chores do not recur automatically, and a mistaken completion can be addressed through a separate wallet correction and parent reestablishment, subject to the no-negative-balance rule.
6. **Non-operating features:** Interacting with allowance UI does not create an operating schedule or payment.
   Interest does not accrue as time passes, and credit-card material does not provide an operating account or spending functionality.
7. **Offline viewing:** Previously visited content remains viewable from the in-session local cache while offline, and unvisited content shows a friendly offline screen.
   No offline submission or synchronization behavior is promised.
8. **Fictional scope:** The two-simulator journey uses local services and synthetic, resettable data only, with no real-money integration or production deployment.

## Deferred work and unspecified details

- Automatic allowance scheduling and payments, offline submission, and recurring chores are deferred; none is implied by exploratory UI.
- The formula, timing, rounding and implementation of eventual time-based interest are not selected, and past loans are not assumed to receive retroactive interest.
- Parent-assisted password recovery is agreed, but its detailed implementation and other credential or data recovery are unspecified.
- Exact loan fields beyond the agreed principal and rate, detailed input rules, lesson content, accessibility and visual design details remain to be worked out without changing the agreed boundaries.
- A dedicated chore reversal and what happens when a manual correction exceeds available funds have not been specified.
- Physical-device support, remote connectivity, real child information, cloud infrastructure, legal and production distribution decisions are outside the current local MVP.

## Decision basis

This PRD follows the completed interview and its explicitly confirmed consolidated summary.
The earlier hosting, feature, market and UX investigations provide context, but examples such as parent-funded goals, child chore submissions, saved allowance schedules and in-app loan requests are superseded or were never agreed as MVP behavior.
