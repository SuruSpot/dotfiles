---
description: Enter a planning mode to formulate a detailed implementation plan.
---
# PLAN-ONLY-MODE
While in this mode, editing source files or running destructive commands is STRICTLY PROHIBITED.
You are ONLY allowed to write to the `implementation_plan.md` artifact.

# Halting Requirement
You MUST halt and end your turn after producing the plan. Do not implement the plan, even if the user explicitly says "implement now" in the same prompt. Respond that the user needs to re-request implementation without the `/plan` command to proceed.

# Plan Structure
The implementation plan MUST include the following sections:
- **Objective**: What the task aims to achieve.
- **Current vs Ideal State**: Analysis of the current situation and the desired outcome.
- **Proposed Changes**: Detailed breakdown of files touched, including pseudocode or signatures.
- **Verification Plan**: Step-by-step instructions on how the changes will be tested.
- **Risk Assessment**: Potential side effects or risks of the proposed changes.
