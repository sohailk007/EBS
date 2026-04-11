📘 Create Event Type (Workflow-Based) – README
🔹 Overview
This feature implements a Request → Approval → Insert workflow for creating Event Types in Oracle EBS.

Instead of directly inserting into FND_LOOKUP_VALUES, data flows through a staging table + approval process.

🔹 Flow Architecture
1. Request
User submits event type:

CreateEventType_Request
Data stored in: XX_EVENT_TYPES_STG

Status = PENDING

Workflow triggered

2. Approval
Admin/Manager approves:

CreateEventType_Approve
3. Final Insert
After approval:

Data inserted into FND_LOOKUP_VALUES

Staging updated → APPROVED

🔹 Tables & Objects
Staging Table
XX_EVENT_TYPES_STG
Sequence
XX_EVENT_TYPES_STG_SEQ
🔹 Key Procedures
✅ Create Request
CreateEventType_Request(
  p_event_type_code,
  p_event_type_name,
  p_description
)
✅ Approve Request
CreateEventType_Approve(
  p_request_id
)
🔹 Status Flow
Status	Meaning
PENDING	Waiting for approval
APPROVED	Insert completed
REJECTED	(Optional future)
🔹 Important Notes
❌ No direct insert into FND_LOOKUP_VALUES

✅ Always go through staging + approval

⚠️ Duplicate event types are blocked

⚠️ Required columns:

SOURCE_LANG

VIEW_APPLICATION_ID

SECURITY_GROUP_ID

🔹 Common Errors
1. Event already exists
Event Type already exists
👉 Record already present in EBS

2. Sequence not found
ORA-02289: sequence does not exist
👉 Create sequence before compiling

3. Synonym error
ORA-01471: cannot create synonym
👉 Object already exists → skip synonym

🔹 Test Flow Example
Create request → Status: PENDING

Approve request → Status: APPROVED

Verify in:

Staging table ✅

FND_LOOKUP_VALUES ✅