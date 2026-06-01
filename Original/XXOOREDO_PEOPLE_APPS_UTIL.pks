create or replace PACKAGE XXOOREDO_PEOPLE_APPS_UTIL AS

/* =========================================================================
   PROCEDURE Name : OH-09: GetAbsenceList
   Description    : Returns List of employees who are absent today.
                    If Specific Employee detai is passed as input 
     then return his absent reporting employee Details
   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0        30.Jan.2026    Initial Creation
   ========================================================================= */

  PROCEDURE getAbsenceList (p_emp_num          IN VARCHAR2 DEFAULT NULL, 
                            p_email            IN VARCHAR2 DEFAULT NULL, 
                            p_username         IN VARCHAR2 DEFAULT NULL, 
                            x_return_status    OUT VARCHAR2,
                            x_msg_data         OUT VARCHAR2,
                            p_recordset        OUT SYS_REFCURSOR
                            );       
  /* =========================================================================
   PROCEDURE Name : OH-49: getspecialDay
   Description    : Get employees whose birthday or work anniversary falls in next input days.
                    If Specific Employee detail is passed as an input 
                    then return his reporting employee Details whose birhtday/anniversary is expected in next input days.
   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0   30.Jan.2026  Initial Creation
   ========================================================================= */

  PROCEDURE getSpecialDay (
                            p_num_of_days     IN NUMBER,
                            p_emp_num         IN VARCHAR2 DEFAULT NULL, 
                            p_email           IN VARCHAR2 DEFAULT NULL,  
                            p_username        IN VARCHAR2 DEFAULT NULL,  
                            x_return_status   OUT VARCHAR2, 
                            x_msg_data        OUT VARCHAR2, 
                            p_recordset       OUT SYS_REFCURSOR 
                            );   

  /* =========================================================================
   PROCEDURE Name : OH-08: getbirthdaylist
   Description    : Get employees whose birthday falls in next input days.
                    If Specific Employee detail is passed as an input 
                    then return his reporting employee Details whose birhtday is expected in next input days.
   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0   30.Jan.2026  Initial Creation
   ========================================================================= */

  PROCEDURE getBirthdayList (
                             p_num_of_days      IN NUMBER,
                             p_emp_num          IN VARCHAR2 DEFAULT NULL, 
                             p_email            IN VARCHAR2 DEFAULT NULL,  
                             p_username         IN VARCHAR2 DEFAULT NULL,  
                             x_return_status    OUT VARCHAR2, 
                             x_msg_data         OUT VARCHAR2, 
                             p_recordset        OUT SYS_REFCURSOR 
                           );

   /* =========================================================================
   PROCEDURE Name : OH-17: searchEmployee
   Description    : Performs a wildcard search for employees based on Name, Emp Number, or Display Name.
                    Return list of employees who is matching with his employee id/fname/last name/display name/family name
   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0   30.Jan.2026  Initial Creation
   ========================================================================= */

  PROCEDURE searchEmployee ( 
    p_emp_num        IN VARCHAR2 DEFAULT NULL, 
    p_name           IN VARCHAR2 DEFAULT NULL, 
    p_search_limit   IN NUMBER   DEFAULT 10,
    p_department_id  IN NUMBER   DEFAULT NULL,   -- Department ID filter
    x_return_status  OUT VARCHAR2, 
    x_msg_data       OUT VARCHAR2, 
    p_recordset      OUT SYS_REFCURSOR 
);
  /* =========================================================================
   PROCEDURE Name : OH-48: getEmployeesOffThisWeek
   Description    : Returns List of employees who are absent in specific date range.
                    If Specific Employee detai is passed as input 
                    then return his absent reporting employee Details.
   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0        30.Jan.2026    Initial Creation

   Md Sohail Ali              1.1      07.Apr.2026    Fixed dual-open bug; added
                                                      department filter to supervisor
                                                      path; added p_username param;
                                                      removed duplicate join condition
   ========================================================================= */

  PROCEDURE getEmployeesOffThisWeek
  ( p_emp_num       IN  VARCHAR2 DEFAULT NULL,
    p_email         IN  VARCHAR2 DEFAULT NULL,
    p_username      IN  VARCHAR2 DEFAULT NULL,   -- was missing in original
    p_department    IN  VARCHAR2 DEFAULT NULL,
    p_start_date    IN  VARCHAR2 DEFAULT NULL,
    p_end_date      IN  VARCHAR2 DEFAULT NULL,
    x_return_status OUT VARCHAR2,
    x_msg_data      OUT VARCHAR2,
    p_recordset     OUT SYS_REFCURSOR
  );  
  /* =========================================================================
   PROCEDURE Name : OH-13: GetPaySlip
   Description    : Get the payslip and allowance, deductions of an employee based on employee number,
                    month and year.
                    It retrives basic salary, Transport allowance, Job allowance.
                    Also deductions such as Mobile, Social Security deductions etc.

   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0   30.Jan.2026  Initial Creation
   ========================================================================= */
  
  PROCEDURE GetPayslip (
                       p_emp_num        IN VARCHAR2, 
                       p_month_year     IN VARCHAR2 DEFAULT NULL,  
                       x_return_status  OUT VARCHAR2,  
                       x_msg_data       OUT VARCHAR2,  
                       p_recordset      OUT SYS_REFCURSOR, 
                       p_allowances     OUT SYS_REFCURSOR,
                       p_deductions     OUT SYS_REFCURSOR                       
                       );
                       
  PROCEDURE getMyTeamMembers 
         (p_emp_num          IN  VARCHAR2 DEFAULT NULL, 
							   x_return_status    OUT VARCHAR2,
							   x_msg_data         OUT VARCHAR2,
							   p_reporting_emp    OUT SYS_REFCURSOR,
          p_mgr              OUT SYS_REFCURSOR
							  );
  /* =========================================================================
   PROCEDURE Name : OH-09: getWfhList
   Description    : Returns List of employees who are WFH today.
     then return his absent reporting employee Details
   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0        17.Feb.2026    Initial Creation
   ========================================================================= */

  PROCEDURE getWfhList (p_emp_num          IN VARCHAR2 DEFAULT NULL, 
                        x_return_status    OUT VARCHAR2,
                        x_msg_data         OUT VARCHAR2,
                        p_recordset        OUT SYS_REFCURSOR
                     );
  /*PROCEDURE addDependants
            (
             p_emp_num          IN VARCHAR2,
             p_first_name       IN VARCHAR2,
             p_last_name        IN VARCHAR2,
             p_gender           IN VARCHAR2 DEFAULT NULL,
             p_title            IN VARCHAR2,
             p_date_of_birth    IN VARCHAR2,
             p_cid_expiry_date  IN VARCHAR2 DEFAULT '2090/12/31 10:00:00',
             p_national_identifier IN VARCHAR2 DEFAULT NULL,
             p_contact_type     IN  VARCHAR2 DEFAULT 'M',
             x_return_status    OUT VARCHAR2,
             x_msg_data         OUT VARCHAR2
            );*/
   /* =========================================================================
   PROCEDURE Name : OH-40: getLeaveHistory
   Description    : Returns List leaves taken by an employee. 
                    then return his absent reporting employee Details.
   Change History :                    
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Ansul                      1.0        23.Feb.2026    Initial Creation
   ========================================================================= */

  PROCEDURE getLeaveHistory (p_emp_num       IN VARCHAR2,   
                             x_return_status OUT VARCHAR2,           
                             x_msg_data      OUT VARCHAR2,           
                             p_recordset     OUT SYS_REFCURSOR           
                             );          
  PROCEDURE getDepartment(
                           p_business_group IN  VARCHAR2,
                           x_return_status  OUT VARCHAR2,           
                           x_msg_data       OUT VARCHAR2,             
                           p_recordset      OUT SYS_REFCURSOR    
                          );


/* =========================================================================
   PROCEDURE Name : GetLeaveTypes
   Description    : Returns Leave Types with their details including
                    description, category, effective and end dates.
   Author         : Md Sohail Ali
   Version        : 1.0
   Dated          : 26.Mar.2026
   ========================================================================= */

  PROCEDURE GetLeaveTypes (
                            x_return_status  OUT VARCHAR2,
                            x_msg_data       OUT VARCHAR2,
                            p_recordset      OUT SYS_REFCURSOR
                          );
  
  /* =========================================================================
     PROCEDURE Name : GetEventTypes
     Description    : Returns all training event types / categories used for employee courses and training sessions
     Author         : Md Sohail Ali
     Version        : 1.0
     Dated          : 30-Mar-2026
  ========================================================================= */
  PROCEDURE GetEventTypes (
    x_return_status OUT VARCHAR2,
    x_msg_data      OUT VARCHAR2,
    p_recordset     OUT SYS_REFCURSOR
  );
  
   /* ----------------------------------------------------------
     STEP 1+2+3: Submit request
     Stores all data in WF_ITEM_ATTRIBUTE_VALUES
     Sends approval notification
  ---------------------------------------------------------- */
  
  c_item_type  CONSTANT VARCHAR2(8) := 'XXOTAWF';
  
  PROCEDURE CreateEventType
  (
    p_business_group_id       IN  NUMBER,
    p_org_id                  IN  NUMBER,
    p_activity_name           IN  VARCHAR2,
    p_activity_type           IN  VARCHAR2,
    p_description             IN  VARCHAR2,
    p_duration                IN  NUMBER,
    p_duration_units          IN  VARCHAR2,
    p_intended_audience       IN  VARCHAR2    DEFAULT NULL,
    p_activity_start_date     IN  DATE        DEFAULT TRUNC(SYSDATE),
    p_activity_end_date       IN  DATE        DEFAULT NULL,
    p_vendor_id               IN  NUMBER      DEFAULT NULL,
    p_maximum_attendees       IN  NUMBER      DEFAULT NULL,
    p_minimum_attendees       IN  NUMBER      DEFAULT NULL,
    p_language_id             IN  NUMBER      DEFAULT NULL,
    p_user_status             IN  VARCHAR2    DEFAULT 'A',
    p_event_title             IN  VARCHAR2,
    p_event_type              IN  VARCHAR2,
    p_event_start_date        IN  DATE,
    p_event_end_date          IN  DATE,
    p_event_status            IN  VARCHAR2    DEFAULT 'P',
    p_location_id             IN  NUMBER      DEFAULT NULL,
    p_trainer_id              IN  NUMBER      DEFAULT NULL,
    p_price_basis             IN  VARCHAR2    DEFAULT NULL,
    p_currency_code           IN  VARCHAR2    DEFAULT NULL,
    p_standard_price          IN  NUMBER      DEFAULT NULL,
    p_max_event_attendees     IN  NUMBER      DEFAULT NULL,
    p_min_event_attendees     IN  NUMBER      DEFAULT NULL,
    p_booking_deadline        IN  DATE        DEFAULT NULL,
    p_enrolment_end_date      IN  DATE        DEFAULT NULL,
    p_wf_initiator_person_id  IN  NUMBER,
    p_wf_approver_person_id   IN  NUMBER,
    p_notification_from_role  IN  VARCHAR2    DEFAULT 'SYSADMIN',
    x_return_status           OUT VARCHAR2,
    x_msg_count               OUT NUMBER,
    x_msg_data                OUT VARCHAR2,
    x_wf_item_key             OUT VARCHAR2    -- use this to track the request
  );

  /* ----------------------------------------------------------
     STEP 4: Approval callback
     Called by WF when approver clicks Approve or Reject
  ---------------------------------------------------------- */
  PROCEDURE ProcessApproval
  (
    p_item_type         IN  VARCHAR2,
    p_item_key          IN  VARCHAR2,
    p_action            IN  VARCHAR2,   -- 'APPROVED' or 'REJECTED'
    p_approver_person_id IN NUMBER,
    p_comments          IN  VARCHAR2    DEFAULT NULL,
    x_return_status     OUT VARCHAR2,
    x_msg_data          OUT VARCHAR2
  );

  /* ----------------------------------------------------------
     STEP 5: Final insert ? called after approval
  ---------------------------------------------------------- */
  PROCEDURE ExecuteFinalInsert
  (
    p_item_type           IN  VARCHAR2,
    p_item_key            IN  VARCHAR2,
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2,
    x_activity_version_id OUT NUMBER,
    x_event_id            OUT NUMBER
  );

  /* ----------------------------------------------------------
     UTILITY: Get request status by WF item key
  ---------------------------------------------------------- */
  PROCEDURE GetRequestStatus
  (
    p_item_type         IN  VARCHAR2,
    p_item_key          IN  VARCHAR2,
    x_return_status     OUT VARCHAR2,
    x_msg_data          OUT VARCHAR2,
    p_recordset         OUT SYS_REFCURSOR
  );
  
  
  /* =========================================================================
   PROCEDURE Name : OH-XX: UpdateUserProfile
   Description    : Updates employee profile information including personal
                    details such as known_as, email, date of birth, and
                    national identifier using Oracle HR standard API
                    HR_PERSON_API.update_person.

                    Oracle Standard DML Workflow:
                    ?????????????????????????????
                    STEP 1 : Validate input parameters (fail-fast)
                    STEP 2 : Initialise FND context
                    STEP 3 : Lock & fetch the current person record
                             (FOR UPDATE NOWAIT to follow Oracle locking pattern)
                    STEP 4 : Validate individual field values where needed
                    STEP 5 : Merge incoming values over existing values
                             (NVL-merge so unchanged columns are never blanked)
                    STEP 6 : Call HR_PERSON_API.update_person
                             (p_validate = FALSE  ? real DML commit controlled here)
                    STEP 7 : COMMIT
                    STEP 8 : Populate OUT parameters and DBMS_OUTPUT audit trail

                    Error Handling:
                    ???????????????
                    - FND_MSG_PUB used for message stack (Oracle standard)
                    - ROLLBACK on any unexpected exception
                    - Granular WHEN blocks before WHEN OTHERS

   Change History :
   ========================================================================
   Author              Version   Dated          Details/Revision
   ========================================================================
   Md Sohail Ali       1.0       04.Apr.2026    Initial Creation
                       1.1       04.Apr.2026    Fixed API signature
                       2.0       07.Apr.2026    Full rewrite - Oracle standard
                                                DML pattern, FND_MSG_PUB,
                                                FOR UPDATE NOWAIT, granular
                                                validations, NVL-merge,
                                                p_validate two-pass support
   ========================================================================= */

PROCEDURE UpdateUserProfile
(
    -- ?? Identification (at least one required) ??????????????????????????
    p_emp_num              IN  VARCHAR2  DEFAULT NULL,
    p_email                IN  VARCHAR2  DEFAULT NULL,

    -- ?? Fields to update (at least one required) ????????????????????????
    p_known_as             IN  VARCHAR2  DEFAULT NULL,
    p_date_of_birth        IN  VARCHAR2  DEFAULT NULL,   -- expected: DD-MON-YYYY
    p_national_identifier  IN  VARCHAR2  DEFAULT NULL,
    p_new_email            IN  VARCHAR2  DEFAULT NULL,

    -- ?? Standard OUT ????????????????????????????????????????????????????
    x_return_status        OUT VARCHAR2,   -- 'S' = success, 'E' = error
    x_msg_data             OUT VARCHAR2
);


/* =========================================================================
   PRIVATE HELPER: Execute_Address_Add
   Description  : Isolated wrapper for HR_PERSON_ADDRESS_API.create_person_address.
   ========================================================================= */
PROCEDURE Execute_Address_Add
(
  p_person_id             IN  NUMBER,
  p_primary_flag          IN  VARCHAR2,
  p_style                 IN  VARCHAR2,        -- Address style e.g. 'GEN','US','GB'
  p_date_from             IN  DATE,
  p_date_to               IN  DATE,
  p_address_type          IN  VARCHAR2,
  p_comments              IN  VARCHAR2,
  p_address_line1         IN  VARCHAR2,
  p_address_line2         IN  VARCHAR2,
  p_address_line3         IN  VARCHAR2,
  p_town_or_city          IN  VARCHAR2,
  p_region_1              IN  VARCHAR2,
  p_region_2              IN  VARCHAR2,
  p_region_3              IN  VARCHAR2,
  p_postal_code           IN  VARCHAR2,
  p_country               IN  VARCHAR2,
  p_telephone_number_1    IN  VARCHAR2,
  p_telephone_number_2    IN  VARCHAR2,
  p_telephone_number_3    IN  VARCHAR2,
  x_address_id            OUT NUMBER,
  x_object_version_number OUT NUMBER,
  x_return_status         OUT VARCHAR2,
  x_msg_data              OUT VARCHAR2
);

/* =========================================================================
   PRIVATE HELPER: Execute_Address_Update
   Description  : Isolated wrapper for HR_PERSON_ADDRESS_API.update_person_address.
   ========================================================================= */
PROCEDURE Execute_Address_Update
(
  p_address_id            IN     NUMBER,
  p_object_version_number IN OUT NUMBER,
  p_date_from             IN     DATE,
  p_date_to               IN     DATE,
  p_address_type          IN     VARCHAR2,
  p_comments              IN     VARCHAR2,
  p_primary_flag          IN     VARCHAR2,
  p_address_line1         IN     VARCHAR2,
  p_address_line2         IN     VARCHAR2,
  p_address_line3         IN     VARCHAR2,
  p_town_or_city          IN     VARCHAR2,
  p_region_1              IN     VARCHAR2,
  p_region_2              IN     VARCHAR2,
  p_region_3              IN     VARCHAR2,
  p_postal_code           IN     VARCHAR2,
  p_country               IN     VARCHAR2,
  p_telephone_number_1    IN     VARCHAR2,
  p_telephone_number_2    IN     VARCHAR2,
  p_telephone_number_3    IN     VARCHAR2,
  x_return_status         OUT    VARCHAR2,
  x_msg_data              OUT    VARCHAR2
);

/* =========================================================================
   PROCEDURE Name : ProcessAddressApproval
   ========================================================================= */
PROCEDURE ProcessAddressApproval
(
  p_item_type          IN  VARCHAR2,
  p_item_key           IN  VARCHAR2,
  p_action             IN  VARCHAR2,
  p_approver_person_id IN  NUMBER,
  p_comments           IN  VARCHAR2 DEFAULT NULL,
  x_return_status      OUT VARCHAR2,
  x_msg_data           OUT VARCHAR2
);



  PROCEDURE GetMyRequests (
    p_emp_num       IN  VARCHAR2 DEFAULT NULL,
    p_email         IN  VARCHAR2 DEFAULT NULL,
    p_username      IN  VARCHAR2 DEFAULT NULL,
    p_request_type  IN  VARCHAR2 DEFAULT 'ALL',
    p_status_filter IN  VARCHAR2 DEFAULT 'ALL',
    p_date_from     IN  VARCHAR2 DEFAULT NULL,
    p_date_to       IN  VARCHAR2 DEFAULT NULL,
    x_return_status OUT VARCHAR2,
    x_msg_data      OUT VARCHAR2,
    p_recordset     OUT SYS_REFCURSOR
  );
  
  /* =========================================================================
     OH-50: AddEmployeeCivilId
     Description : Adds a new Civil ID (national document) record for an
                   employee via Oracle HR standard DML workflow:
                   Validate > FND Init > Derive person_id (FOR UPDATE NOWAIT)
                   > Duplicate check > HR_PERSON_API.update_person (CORRECTION)
                   > COMMIT > Audit trail.
 
                   Civil ID is stored in PER_ALL_PEOPLE_F.NATIONAL_IDENTIFIER.
                   The expiry date is stored in the person DFF
                   PER_INFORMATION1 (configurable per localization).
 
                   Oracle Standard DML Workflow Steps:
                   STEP 1  Validate input parameters (fail-fast)
                   STEP 2  Initialise FND context
                   STEP 3  Lock & fetch current person row (FOR UPDATE NOWAIT)
                   STEP 4  Validate Civil ID not already present
                   STEP 5  Validate Civil ID format / length
                   STEP 6  Validate expiry date (format + future check)
                   STEP 7  NVL-merge incoming values over DB values
                   STEP 8  Call HR_PERSON_API.update_person (p_validate=FALSE)
                   STEP 9  COMMIT
                   STEP 10 Populate OUT params and write DBMS_OUTPUT audit
 
     Change History :
     =========================================================================
     Author              Version   Dated          Details/Revision
     =========================================================================
     Md Sohail Ali       1.0       13.Apr.2026    Initial Creation
     ========================================================================= */
  PROCEDURE AddEmployeeCivilId
  (
    -- Identification (at least one required)
    p_emp_num             IN  VARCHAR2 DEFAULT NULL,
    p_email               IN  VARCHAR2 DEFAULT NULL,
    -- Civil ID fields
    p_civil_id            IN  VARCHAR2,                     -- National Identifier
    p_civil_id_expiry     IN  VARCHAR2 DEFAULT NULL,        -- DD-MON-YYYY
    -- Standard OUT
    x_return_status       OUT VARCHAR2,   -- 'S' success  'E' error
    x_msg_data            OUT VARCHAR2
  );
 
  /* =========================================================================
     OH-51: UpdateEmployeeCivilId
     Description : Updates an existing Civil ID (national document) record
                   for an employee via Oracle HR standard DML workflow.
                   Follows the same 10-step pattern as AddEmployeeCivilId
                   with the additional STEP 4 variant: validates that a
                   Civil ID is already present before allowing an update,
                   and prevents a no-op update when the same value is passed.
 
                   Oracle Standard DML Workflow Steps:
                   STEP 1  Validate input parameters (fail-fast)
                   STEP 2  Initialise FND context
                   STEP 3  Lock & fetch current person row (FOR UPDATE NOWAIT)
                   STEP 4  Validate Civil ID currently exists (must ADD first)
                   STEP 5  Validate incoming Civil ID differs from current
                           (prevent no-op update)
                   STEP 6  Validate new Civil ID format / length
                   STEP 7  Validate new Civil ID uniqueness (no dup on index)
                   STEP 8  Validate expiry date (format + future check)
                   STEP 9  NVL-merge incoming values over DB values
                   STEP 10 Call HR_PERSON_API.update_person (p_validate=FALSE)
                   STEP 11 COMMIT
                   STEP 12 Populate OUT params and write DBMS_OUTPUT audit
 
     Change History :
     =========================================================================
     Author              Version   Dated          Details/Revision
     =========================================================================
     Md Sohail Ali       1.0       13.Apr.2026    Initial Creation
     ========================================================================= */
  PROCEDURE UpdateEmployeeCivilId
  (
    -- Identification (at least one required)
    p_emp_num             IN  VARCHAR2 DEFAULT NULL,
    p_email               IN  VARCHAR2 DEFAULT NULL,
    -- Civil ID fields
    p_new_civil_id        IN  VARCHAR2,                     -- New National Identifier
    p_civil_id_expiry     IN  VARCHAR2 DEFAULT NULL,        -- DD-MON-YYYY
    -- Standard OUT
    x_return_status       OUT VARCHAR2,   -- 'S' success  'E' error
    x_msg_data            OUT VARCHAR2
  );

                          
END XXOOREDO_PEOPLE_APPS_UTIL;