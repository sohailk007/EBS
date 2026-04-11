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
   ========================================================================= */

  PROCEDURE getEmployeesOffThisWeek (p_emp_num          IN VARCHAR2 DEFAULT NULL, 
                                     p_email            IN VARCHAR2 DEFAULT NULL, 
                                     p_department       IN VARCHAR2 DEFAULT NULL,
                                     p_start_date       IN VARCHAR2 DEFAULT NULL,
                                     p_end_date         IN VARCHAR2 DEFAULT NULL,                                     
                                     x_return_status    OUT VARCHAR2,
                                     x_msg_data         OUT VARCHAR2,
                                     p_recordset        OUT SYS_REFCURSOR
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
                    Accepts employee number or email to identify the person.
   Change History :
   ========================================================================
   Author                Version    Dated        Details/Revision
   ========================================================================
   Md Sohail Ali                    1.0    04.Apr.2026  Initial Creation
                          1.1    04.Apr.2026  Fixed API signature - matched
                                                 exact params from all_arguments
                                                 p_validate=BOOLEAN (pos 1),
                                                 p_employee_number=IN/OUT (pos 13),
                                                 p_email_address param corrected
   ========================================================================= */

PROCEDURE UpdateUserProfile
(
    p_emp_num              IN  VARCHAR2 DEFAULT NULL,
    p_email                IN  VARCHAR2 DEFAULT NULL,
    p_known_as             IN  VARCHAR2 DEFAULT NULL,
    p_date_of_birth        IN  VARCHAR2 DEFAULT NULL,   -- DD-MON-YYYY
    p_national_identifier  IN  VARCHAR2 DEFAULT NULL,
    p_new_email            IN  VARCHAR2 DEFAULT NULL,
    x_return_status        OUT VARCHAR2,
    x_msg_data             OUT VARCHAR2
);
  
                          
END XXOOREDO_PEOPLE_APPS_UTIL;