create or replace PACKAGE XXOOREDO_PEOPLE_APPS_UTIL AS

  /* =========================================================================
    PACKAGE        : XXOOREDO_PEOPLE_APPS_UTIL
    PURPOSE        : Central utility package for Ooredoo People Apps - HR
                      self-service lookups, leave / payslip enquiries, training
                      event creation workflow, profile / civil-id updates,
                      address add & update workflow, request tracking.
    ========================================================================= */


  /* =========================================================================
    PACKAGE-LEVEL CONSTANTS
    ========================================================================= */
    c_item_type  CONSTANT VARCHAR2(8) := 'XXOTAWF';


  /* =========================================================================
    PROCEDURE Name : OH-09: getAbsenceList
    Description    : Returns List of employees who are absent today.
                      If Specific Employee detail is passed as input
                      then return his absent reporting employee Details.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        30.Jan.2026      Initial Creation
    ========================================================================= */
    PROCEDURE getAbsenceList
    (
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      p_email            IN  VARCHAR2 DEFAULT NULL,
      p_username         IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-49: getSpecialDay
    Description    : Get employees whose birthday or work anniversary falls
                      in the next input days. If a specific employee detail is
                      passed, return his reporting employee details whose
                      birthday / anniversary is expected in the next input days.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        30.Jan.2026      Initial Creation
    ========================================================================= */
    PROCEDURE getSpecialDay
    (
      p_num_of_days      IN  NUMBER,
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      p_email            IN  VARCHAR2 DEFAULT NULL,
      p_username         IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-08: getBirthdayList
    Description    : Get employees whose birthday falls in the next input
                      days. If a specific employee detail is passed, return
                      his reporting employee details whose birthday is
                      expected in the next input days.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        30.Jan.2026      Initial Creation
    ========================================================================= */
    PROCEDURE getBirthdayList
    (
      p_num_of_days      IN  NUMBER,
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      p_email            IN  VARCHAR2 DEFAULT NULL,
      p_username         IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-17: searchEmployee
    Description    : Performs a wildcard search for employees based on Name,
                      Emp Number or Display Name. Returns list of employees
                      matching employee id / first name / last name /
                      display name / family name.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        30.Jan.2026      Initial Creation
    Md Sohail Ali         1.1        27.Mar.2026      Added department filter
    ========================================================================= */
    PROCEDURE searchEmployee
    (
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      p_name             IN  VARCHAR2 DEFAULT NULL,
      p_search_limit     IN  NUMBER   DEFAULT 10,
      p_department_id    IN  NUMBER   DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-48: getEmployeesOffThisWeek
    Description    : Returns List of employees who are absent in specific
                      date range. If a specific employee detail is passed,
                      return his absent reporting employee details.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        30.Jan.2026      Initial Creation
    Md Sohail Ali         1.1        07.Apr.2026      Fixed dual-open bug;
                                                      added department filter
                                                      to supervisor path;
                                                      added p_username param;
                                                      removed duplicate join
    ========================================================================= */
    PROCEDURE getEmployeesOffThisWeek
    (
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      p_email            IN  VARCHAR2 DEFAULT NULL,
      p_username         IN  VARCHAR2 DEFAULT NULL,
      p_department       IN  VARCHAR2 DEFAULT NULL,
      p_start_date       IN  VARCHAR2 DEFAULT NULL,
      p_end_date         IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-13: GetPayslip
    Description    : Get the payslip and allowance / deductions of an
                      employee based on employee number, month and year.
                      Retrieves basic salary, Transport allowance, Job
                      allowance and deductions such as Mobile, Social
                      Security etc.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        30.Jan.2026      Initial Creation
    ========================================================================= */
    PROCEDURE GetPayslip
    (
      p_emp_num          IN  VARCHAR2,
      p_month_year       IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR,
      p_allowances       OUT SYS_REFCURSOR,
      p_deductions       OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : getMyTeamMembers
    Description    : Returns direct reports and the manager of the supplied
                      employee number.
    ========================================================================= */
    PROCEDURE getMyTeamMembers
    (
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_reporting_emp    OUT SYS_REFCURSOR,
      p_mgr              OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-09: getWfhList
    Description    : Returns List of employees who are WFH today, and if an
                      emp_num is passed, the WFH reporting employees.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        17.Feb.2026      Initial Creation
    ========================================================================= */
    PROCEDURE getWfhList
    (
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


    /*  Commented out - kept for reference only.
    PROCEDURE addDependants
    (
      p_emp_num             IN  VARCHAR2,
      p_first_name          IN  VARCHAR2,
      p_last_name           IN  VARCHAR2,
      p_gender              IN  VARCHAR2 DEFAULT NULL,
      p_title               IN  VARCHAR2,
      p_date_of_birth       IN  VARCHAR2,
      p_cid_expiry_date     IN  VARCHAR2 DEFAULT '2090/12/31 10:00:00',
      p_national_identifier IN  VARCHAR2 DEFAULT NULL,
      p_contact_type        IN  VARCHAR2 DEFAULT 'M',
      x_return_status       OUT VARCHAR2,
      x_msg_data            OUT VARCHAR2
    );
    */


  /* =========================================================================
    PROCEDURE Name : OH-40: getLeaveHistory
    Description    : Returns list of leaves taken by an employee.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        23.Feb.2026      Initial Creation
    ========================================================================= */
    PROCEDURE getLeaveHistory_o1
    (
      p_emp_num          IN  VARCHAR2,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );

  PROCEDURE getLeaveHistory 
            (p_emp_num          IN  VARCHAR2, 
             p_start_date       IN  DATE,      -- Added start date parameter
             p_end_date         IN  DATE,      -- Added end date parameter
             x_return_status    OUT VARCHAR2,
             x_msg_data         OUT VARCHAR2,
             p_recordset        OUT SYS_REFCURSOR
             );

  /* =========================================================================
    PROCEDURE Name : getDepartment
    Description    : Returns list of departments for a given business group.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Ansul                 1.0        28.Feb.2026      Initial Creation
    ========================================================================= */
    PROCEDURE getDepartment
    (
      p_business_group   IN  VARCHAR2,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );

    /* =========================================================================
    PROCEDURE Name : OH-40: getGlobalDepartment
    Description    : Returns List of departments.
    Change History :                    
    ========================================================================
    Author                Version    Dated        Details/Revision
    ========================================================================
    Gayathiri             1.0        15.May.2026    Initial Creation
    ========================================================================= */
    
    PROCEDURE getGlobalDepartments
    (
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );

  /* =========================================================================
    PROCEDURE Name : GetLeaveTypes
    Description    : Returns Leave Types with description, category,
                      effective and end dates.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        26.Mar.2026      Initial Creation
    ========================================================================= */
    PROCEDURE GetLeaveTypes
    (
      p_business_group_name IN VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : GetEventTypes
    Description    : Returns all training event types / categories used for
                      employee courses and training sessions.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        30.Mar.2026      Initial Creation
    ========================================================================= */
    PROCEDURE GetEventTypes
    (
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    TRAINING EVENT WORKFLOW (STEP 1+2+3: Submit request)
    PROCEDURE Name : CreateEventType
    Description    : Stores all data in WF_ITEM_ATTRIBUTE_VALUES and sends
                      the approval notification. Returns x_wf_item_key so the
                      caller can track the request.
    ========================================================================= */
    PROCEDURE CreateEventType
    (
      p_business_group_id      IN  NUMBER,
      p_org_id                 IN  NUMBER,
      p_activity_name          IN  VARCHAR2,
      p_activity_type          IN  VARCHAR2,
      p_description            IN  VARCHAR2,
      p_duration               IN  NUMBER,
      p_duration_units         IN  VARCHAR2,
      p_intended_audience      IN  VARCHAR2 DEFAULT NULL,
      p_activity_start_date    IN  DATE     DEFAULT TRUNC(SYSDATE),
      p_activity_end_date      IN  DATE     DEFAULT NULL,
      p_vendor_id              IN  NUMBER   DEFAULT NULL,
      p_maximum_attendees      IN  NUMBER   DEFAULT NULL,
      p_minimum_attendees      IN  NUMBER   DEFAULT NULL,
      p_language_id            IN  NUMBER   DEFAULT NULL,
      p_user_status            IN  VARCHAR2 DEFAULT 'A',
      p_event_title            IN  VARCHAR2,
      p_event_type             IN  VARCHAR2,
      p_event_start_date       IN  DATE,
      p_event_end_date         IN  DATE,
      p_event_status           IN  VARCHAR2 DEFAULT 'P',
      p_location_id            IN  NUMBER   DEFAULT NULL,
      p_trainer_id             IN  NUMBER   DEFAULT NULL,
      p_price_basis            IN  VARCHAR2 DEFAULT NULL,
      p_currency_code          IN  VARCHAR2 DEFAULT NULL,
      p_standard_price         IN  NUMBER   DEFAULT NULL,
      p_max_event_attendees    IN  NUMBER   DEFAULT NULL,
      p_min_event_attendees    IN  NUMBER   DEFAULT NULL,
      p_booking_deadline       IN  DATE     DEFAULT NULL,
      p_enrolment_end_date     IN  DATE     DEFAULT NULL,
      p_wf_initiator_person_id IN  NUMBER,
      p_wf_approver_person_id  IN  NUMBER,
      p_notification_from_role IN  VARCHAR2 DEFAULT 'SYSADMIN',
      x_return_status          OUT VARCHAR2,
      x_msg_count              OUT NUMBER,
      x_msg_data               OUT VARCHAR2,
      x_wf_item_key            OUT VARCHAR2
    );


  /* =========================================================================
    TRAINING EVENT WORKFLOW (STEP 4: Approval callback)
    PROCEDURE Name : ProcessApproval
    Description    : Called by WF when the approver clicks Approve or Reject
                      on a training-event-type request.
    ========================================================================= */
    PROCEDURE ProcessApproval
    (
      p_item_type          IN  VARCHAR2,
      p_item_key           IN  VARCHAR2,
      p_action             IN  VARCHAR2,         -- 'APPROVED' or 'REJECTED'
      p_approver_person_id IN  NUMBER,
      p_comments           IN  VARCHAR2 DEFAULT NULL,
      x_return_status      OUT VARCHAR2,
      x_msg_data           OUT VARCHAR2
    );


  /* =========================================================================
    TRAINING EVENT WORKFLOW (STEP 5: Final insert after approval)
    PROCEDURE Name : ExecuteFinalInsert
    Description    : Performs the final OTA inserts once a request is approved.
    ========================================================================= */
    PROCEDURE ExecuteFinalInsert
    (
      p_item_type           IN  VARCHAR2,
      p_item_key            IN  VARCHAR2,
      x_return_status       OUT VARCHAR2,
      x_msg_data            OUT VARCHAR2,
      x_activity_version_id OUT NUMBER,
      x_event_id            OUT NUMBER
    );


  /* =========================================================================
    UTILITY - GetRequestStatus
    Description    : Returns request status by WF item key.
    ========================================================================= */
    PROCEDURE GetRequestStatus
    (
      p_item_type        IN  VARCHAR2,
      p_item_key         IN  VARCHAR2,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-XX: UpdateUserProfile
    Description    : Updates employee profile information - known_as,
                      date of birth, national identifier and email - using
                      HR_PERSON_API.update_person.

                      Oracle Standard DML Workflow:
                      STEP 1  Validate input parameters (fail-fast)
                      STEP 2  Initialise FND context
                      STEP 3  Lock & fetch the current person record
                              (FOR UPDATE NOWAIT)
                      STEP 4  Validate individual field values where needed
                      STEP 5  NVL-merge incoming values over existing values
                      STEP 6  Call HR_PERSON_API.update_person (p_validate=FALSE)
                      STEP 7  COMMIT
                      STEP 8  Populate OUT parameters & audit trail

                      Error Handling:
                      - FND_MSG_PUB used for message stack
                      - ROLLBACK on any unexpected exception
                      - Granular WHEN blocks before WHEN OTHERS
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        04.Apr.2026      Initial Creation
                          1.1        04.Apr.2026      Fixed API signature
                          2.0        07.Apr.2026      Full rewrite - Oracle
                                                      standard DML pattern,
                                                      FND_MSG_PUB, FOR UPDATE
                                                      NOWAIT, granular
                                                      validations, NVL-merge
    ========================================================================= */
    PROCEDURE UpdateUserProfile
    (
      p_emp_num              IN  VARCHAR2 DEFAULT NULL,
      p_email                IN  VARCHAR2 DEFAULT NULL,
      p_known_as             IN  VARCHAR2 DEFAULT NULL,
      p_date_of_birth        IN  VARCHAR2 DEFAULT NULL,   -- DD-MON-YYYY
      p_national_identifier  IN  VARCHAR2 DEFAULT NULL,
      p_new_email            IN  VARCHAR2 DEFAULT NULL,
      x_return_status        OUT VARCHAR2,                -- 'S' success, 'E' error
      x_msg_data             OUT VARCHAR2
    );


  /* =========================================================================
    ADDRESS WORKFLOW - HRSSA / hr_api_transactions pattern
    -------------------------------------------------------------------------
    Add_Address              : Submits an ADDRESS-ADD SSA transaction
    Update_Address           : Submits an ADDRESS-UPDATE SSA transaction
    ProcessAddressApproval   : Approval callback (Approve / Reject)
    ========================================================================= */

  /* =========================================================================
    PROCEDURE Name : Add_Address
    Description    : Submits an employee ADDRESS-ADD self-service transaction
                      into hr_api_transactions and starts the standard HRSSA
                      workflow HR_PERSONAL_INFO_JSP_PRC for approval.
                      Accepts Kuwait-style fields (Governorate, Area, Block,
                      Street, Building, Floor, Apartment, Mobile, Phone Ext).
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        22.Apr.2026      Initial Creation
    ========================================================================= */
   PROCEDURE Add_Address (
    p_emp_num           IN VARCHAR2 DEFAULT NULL,
    p_email             IN VARCHAR2 DEFAULT NULL,
    p_username          IN VARCHAR2 DEFAULT NULL,
    p_effective_date    IN DATE,
    p_governorate       IN VARCHAR2,
    p_area              IN VARCHAR2,
    p_block             IN VARCHAR2,
    p_street            IN VARCHAR2,
    p_building          IN VARCHAR2,
    p_floor             IN VARCHAR2 DEFAULT NULL,
    p_apartment         IN VARCHAR2 DEFAULT NULL,
    p_mobile_number     IN VARCHAR2 DEFAULT NULL,
    p_phone_extension   IN VARCHAR2 DEFAULT NULL,
    p_primary_flag      IN VARCHAR2,
    p_document_id      IN  NUMBER,
    x_return_status     OUT VARCHAR2,
    x_msg_data          OUT VARCHAR2,
    p_recordset         OUT SYS_REFCURSOR
);


  /* =========================================================================
    PROCEDURE Name : Update_Address
    Description    : Submits an employee ADDRESS-UPDATE self-service
                      transaction into hr_api_transactions. p_address_id
                      identifies which per_addresses row to modify. Any
                      address field left NULL keeps the existing DB value
                      (NVL-merge is applied in ProcessAddressApproval).
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        22.Apr.2026      Initial Creation
    ========================================================================= */
  PROCEDURE Update_Address
(
    p_emp_num           IN  VARCHAR2 DEFAULT NULL,
    p_email             IN  VARCHAR2 DEFAULT NULL,
    p_username          IN  VARCHAR2 DEFAULT NULL,
    p_address_id        IN  NUMBER,
    p_effective_date    IN  DATE,
    p_governorate       IN  VARCHAR2 DEFAULT NULL,
    p_area              IN  VARCHAR2 DEFAULT NULL,
    p_block             IN  VARCHAR2 DEFAULT NULL,
    p_street            IN  VARCHAR2 DEFAULT NULL,
    p_building          IN  VARCHAR2 DEFAULT NULL,
    p_floor             IN  VARCHAR2 DEFAULT NULL,
    p_apartment         IN  VARCHAR2 DEFAULT NULL,
    p_mobile_number     IN  VARCHAR2 DEFAULT NULL,
    p_phone_extension   IN  VARCHAR2 DEFAULT NULL,
    p_primary_flag      IN VARCHAR2,
    p_document_id      IN  NUMBER,
    x_return_status     OUT VARCHAR2,
    x_msg_data          OUT VARCHAR2,
    p_recordset         OUT SYS_REFCURSOR
);


  /* =========================================================================
    PROCEDURE Name : ProcessAddressApproval
    Description    : Workflow callback invoked when the approver clicks
                      Approve or Reject on an address SSA request.

                      Reads the XML payload from hr_api_transactions, maps
                      Kuwait-style fields to HR columns, calls
                      HR_PERSON_ADDRESS_API to persist, then updates the
                      transaction status and sends the outcome notification.

                      Approver is identified by emp_num / email / username
                      (at least one required) following the package-wide
                      identification pattern.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        07.Apr.2026      Initial (WF attr based)
    Md Sohail Ali         2.0        22.Apr.2026      Rewritten for HRSSA
                                                      pattern (reads
                                                      hr_api_transactions
                                                      XML, calls
                                                      HR_PERSON_ADDRESS_API)
    Md Sohail Ali         3.0        22.Apr.2026      Replaced
                                                      p_approver_person_id
                                                      with p_emp_num /
                                                      p_email / p_username
    ========================================================================= */


  PROCEDURE ProcessAddressApproval
  (
    p_notification_id    IN  NUMBER,
    p_action             IN  VARCHAR2,   -- 'APPROVE' or 'REJECT'
    p_comment            IN  VARCHAR2,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2,
    p_recordset          OUT SYS_REFCURSOR
  );


  /* =========================================================================
    PROCEDURE Name : GetMyRequests
    Description    : Returns a combined list of the caller's submitted
                      requests (address add / update, training event create)
                      with status, filtered by request type, status and
                      submission date range.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        13.Apr.2026      Initial Creation
    ========================================================================= */
    PROCEDURE GetMyRequests
    (
      p_emp_num          IN  VARCHAR2 DEFAULT NULL,
      p_email            IN  VARCHAR2 DEFAULT NULL,
      p_username         IN  VARCHAR2 DEFAULT NULL,
      p_request_type     IN  VARCHAR2 DEFAULT 'ALL',
      p_status_filter    IN  VARCHAR2 DEFAULT 'ALL',
      p_date_from        IN  VARCHAR2 DEFAULT NULL,
      p_date_to          IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : OH-50: AddEmployeeCivilId
    Description    : Adds a new Civil ID (national document) record for an
                      employee via Oracle HR standard DML workflow.
                      Civil ID is stored in PER_ALL_PEOPLE_F.NATIONAL_IDENTIFIER.
                      The expiry date is stored in the person DFF
                      PER_INFORMATION1.

                      Oracle Standard DML Workflow Steps:
                      STEP 1   Validate input parameters (fail-fast)
                      STEP 2   Initialise FND context
                      STEP 3   Lock & fetch current person row (FOR UPDATE NOWAIT)
                      STEP 4   Validate Civil ID not already present
                      STEP 5   Validate Civil ID format / length
                      STEP 6   Validate expiry date (format + future check)
                      STEP 7   NVL-merge incoming values over DB values
                      STEP 8   Call HR_PERSON_API.update_person (p_validate=FALSE)
                      STEP 9   COMMIT
                      STEP 10  Populate OUT params and write audit trail
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        13.Apr.2026      Initial Creation
    ========================================================================= */
PROCEDURE AddEmployeeCivilId (
    p_emp_num         IN  VARCHAR2 DEFAULT NULL,
    p_email           IN  VARCHAR2 DEFAULT NULL,
    p_username        IN  VARCHAR2 DEFAULT NULL,
    p_new_civil_id    IN  VARCHAR2,
    p_civil_id_expiry IN  VARCHAR2 DEFAULT NULL,
    p_document_id         IN  NUMBER,
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR   -- kept consistent with UpdateMaritalStatus
);


  /* =========================================================================
    PROCEDURE Name : OH-51: UpdateEmployeeCivilId
    Description    : Updates an existing Civil ID record for an employee.
                      Same 10-step pattern as AddEmployeeCivilId plus the
                      extra validations:
                        - Civil ID must already exist (must ADD first)
                        - Incoming value must differ (no-op prevention)
                        - New Civil ID must be unique across active employees
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        13.Apr.2026      Initial Creation
    ========================================================================= */
    
    
      PROCEDURE UpdateEmployeeCivilId (
    p_emp_num         IN  VARCHAR2 DEFAULT NULL,
    p_email           IN  VARCHAR2 DEFAULT NULL,
    p_username        IN  VARCHAR2 DEFAULT NULL,
    p_new_civil_id    IN  VARCHAR2,
    p_civil_id_expiry IN  VARCHAR2 DEFAULT NULL,
    p_document_id         IN  NUMBER,
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR   -- kept consistent with UpdateMaritalStatus
);
    

  PROCEDURE GetCivilIdApproverDetails (
      p_transaction_id   IN  NUMBER   DEFAULT NULL,
      p_notification_id  IN  NUMBER   DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
  );


  PROCEDURE ActionCivilId
  (
    p_notification_id    IN  NUMBER,
    p_action             IN  VARCHAR2,   -- 'APPROVE' or 'REJECT'
    p_comment            IN  VARCHAR2,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2,
    p_recordset          OUT SYS_REFCURSOR
  );
    
    /* =========================================================================
      PROCEDURE Name : GetApproverDetails
      Description    : Returns the full chain of approvers (with requester
                        details, action status, dates, notes) for any HR SSA
                        workflow item, identified by either p_transaction_id
                        or p_notification_id.
      Change History :
      -------------------------------------------------------------------------
      Author                Version    Dated            Details/Revision
      -------------------------------------------------------------------------
      Md Sohail Ali         1.0        28.Apr.2026      Initial Creation
      ========================================================================= */
  /*     
      
    PROCEDURE GetApproverDetails
    (
      p_transaction_id   IN  NUMBER   DEFAULT NULL,
      p_notification_id  IN  NUMBER   DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );
  */

  PROCEDURE GetAddressApproverDetails (
      p_transaction_id   IN  NUMBER   DEFAULT NULL,
      p_notification_id  IN  NUMBER   DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
  );
  
  
  /* =========================================================================
    PROCEDURE Name : GetEvents
    Description    : Returns the list of training events from ota_events with
                      optional status / type / date / title filters. When no
                      status or date filter is supplied, returns only current
                      and upcoming, non-cancelled events.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        31.May.2026      Initial Creation
    ========================================================================= */
    PROCEDURE GetEvents
    (
      p_event_status     IN  VARCHAR2 DEFAULT NULL,
      p_event_type       IN  VARCHAR2 DEFAULT NULL,
      p_start_date_from  IN  DATE     DEFAULT NULL,
      p_start_date_to    IN  DATE     DEFAULT NULL,
      p_title_like       IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    );


  /* =========================================================================
    PROCEDURE Name : GetEventDetails
    Description    : Returns the full details of a single training event,
                      identified by p_event_id.
    Change History :
    -------------------------------------------------------------------------
    Author                Version    Dated            Details/Revision
    -------------------------------------------------------------------------
    Md Sohail Ali         1.0        31.May.2026      Initial Creation
    ========================================================================= */
    PROCEDURE GetEventDetails
    (
      p_event_id         IN  NUMBER,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    ); 
  
  

  END XXOOREDO_PEOPLE_APPS_UTIL;