create or replace PACKAGE XXOOREDO_PEOPLE_APPS AS
/* =========================================================================
   Package Name : XXOOREDO_PEOPLE_APPS
   Description  : Returns Employee Profile details in JSON format.
                  Supports lookup by Employee Number, Email or Username.
   ========================================================================= */

/* =========================================================================
   PROCEDURE Name :GetEmployeeProfile
   Description    : Returns Employee Profile Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author		              Version 		   Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        08.Jan.2026 		Initial Creation
   Lakshmi Narayanan V      1.1        22.Jan.2026    Changes to Validation of the Parameters provided
   Lakshmi Narayanan V      1.2        29.Jan.2026    Changes to get it onto Dataset approach
   Chand Patel              1.3        29.Jan.2026    Added new procedure GetEmployeeDocument
   Prem Mohammed            1.4        17.Feb.2026    Added new procedure GetHolidayList
   ========================================================================= */

  PROCEDURE GetEmployeeProfile (
		  p_emp_num         IN VARCHAR2 DEFAULT NULL,
		  p_email           IN VARCHAR2 DEFAULT NULL,
		  p_username        IN VARCHAR2 DEFAULT NULL,
		  x_return_status   OUT VARCHAR2,
		  x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR
  );

/* =========================================================================
   PROCEDURE Name : GetEmpPicture
   Description    : Returns Employee Profile Picture as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author		              Version 		   Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        30.Jan.2026 		Initial Creation
   ========================================================================= */

  PROCEDURE GetEmpImg (
		  p_emp_num         IN VARCHAR2 DEFAULT NULL,
		  p_email           IN VARCHAR2 DEFAULT NULL,
		  p_username        IN VARCHAR2 DEFAULT NULL,
		  x_return_status   OUT VARCHAR2,
		  x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR
  );

/* =========================================================================
   PROCEDURE Name : GetEmpAddresses
   Description    : Returns Employee Address Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author		              Version 		   Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        30.Jan.2026 		Initial Creation
   ========================================================================= */

  PROCEDURE GetEmpAddresses (
		  p_emp_num         IN VARCHAR2 DEFAULT NULL,
		  p_email           IN VARCHAR2 DEFAULT NULL,
		  p_username        IN VARCHAR2 DEFAULT NULL,
		  x_return_status   OUT VARCHAR2,
		  x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR
  );

/* =========================================================================
   PROCEDURE Name : GetEmpDependants
   Description    : Returns Employee Dependents Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author		              Version 		   Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        15.Jan.2026 		Initial Creation
   Lakshmi Narayanan V      1.1        22.Jan.2026    Changes to Validation of the Parameters provided
   Lakshmi Narayanan V      1.2        28.Jan.2026    Changes to get it onto Dataset approach
   ========================================================================= */

  PROCEDURE GetEmpDependants_o1 (p_emp_num           IN VARCHAR2,
                              p_email             IN VARCHAR2,
                              p_username          IN VARCHAR2,
                              x_return_status    OUT VARCHAR2,
                              x_msg_data         OUT VARCHAR2,
                              p_recordset        OUT SYS_REFCURSOR
);                                 
  
   PROCEDURE GetEmpDependants (p_emp_num           IN VARCHAR2,
                              p_email             IN VARCHAR2,
                              p_username          IN VARCHAR2,
                              x_return_status    OUT VARCHAR2,
                              x_msg_data         OUT VARCHAR2,
                              p_recordset        OUT SYS_REFCURSOR
); 
/* =========================================================================
   PROCEDURE Name : GetEmpQual
   Description    : Returns Employee Qualifications Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Author		  : Lakshmi Narayanan V
   Version 		  : 1.0 
   Dated 		  : 19.Jan.2026 					
   ========================================================================= */
   
  PROCEDURE GetEmpQual (p_emp_num          IN VARCHAR2,
                        p_email            IN VARCHAR2,
                        p_username         IN VARCHAR2,
                        x_return_status   OUT VARCHAR2,
                        x_msg_data        OUT VARCHAR2,
                        p_recordset        OUT SYS_REFCURSOR); 

/* =========================================================================
   PROCEDURE Name : GetEmpDocument
   Description    : Returns Employee Qualifications Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Author		  : Chand Patel
   Version 		  : 1.0 
   Dated 		  : 29.Jan.2026 					
   ========================================================================= */
   
  PROCEDURE GetEmpDocument (p_emp_num          IN VARCHAR2,
                            p_email            IN VARCHAR2,
                            p_username         IN VARCHAR2,
                            x_return_status   OUT VARCHAR2,
                            x_msg_data        OUT VARCHAR2,
                            p_recordset        OUT SYS_REFCURSOR);    
  
  
  /* =========================================================================
   PROCEDURE Name : GetHolidayList
   Description    : Returns List of Holidays with duration calculated
                    from HR.PER_CALENDAR_ENTRIES.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 15.Feb.2026
   ========================================================================= */

  PROCEDURE GetHolidayList (
                            x_return_status   OUT VARCHAR2,
                            x_msg_data        OUT VARCHAR2,
                            p_recordset       OUT SYS_REFCURSOR
                           );
                          
  /* =========================================================================
   PROCEDURE Name : GetEmployeeProbationPeriod
   Description    : Returns Employee Probation Details.
                    Supports lookup by Employee Number, Email Address,
                    or Username.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 18.Feb.2026
   ========================================================================= */

   PROCEDURE GetEmployeeProbationPeriod (
                                          p_emp_num        IN VARCHAR2,
                                          p_email          IN VARCHAR2,
                                          p_username       IN VARCHAR2,
                                          x_return_status  OUT VARCHAR2,
                                          x_msg_data       OUT VARCHAR2,
                                          p_recordset      OUT SYS_REFCURSOR
                                        );

                                 
/* =========================================================================
   PROCEDURE Name : GetDocumentDetails
   Description    : Returns Employee Document Details including document BLOB
                    from Oracle Apps tables. Supports lookup by Employee
                    Number, Email Address, or Username.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 17.Feb.2026
   ========================================================================= */

   PROCEDURE GetDocumentDetails_o1 (
                                  p_emp_num        IN VARCHAR2,
                                  p_email          IN VARCHAR2,
                                  p_username       IN VARCHAR2,
                                  p_document_id    IN NUMBER,
                                  x_return_status  OUT VARCHAR2,
                                  x_msg_data       OUT VARCHAR2,
                                  p_recordset      OUT SYS_REFCURSOR
                                );
     PROCEDURE GetDocumentDetails (
                                  p_emp_num        IN VARCHAR2,
                                  p_email          IN VARCHAR2,
                                  p_username       IN VARCHAR2,
                                  p_document_id    IN NUMBER,
                                  x_return_status  OUT VARCHAR2,
                                  x_msg_data       OUT VARCHAR2,
                                  p_recordset      OUT SYS_REFCURSOR
                                );   
                                
    PROCEDURE UploadEmpDocument (
        p_emp_num          IN VARCHAR2,
        p_email            IN VARCHAR2,
        p_username         IN VARCHAR2,
        p_category_name    IN VARCHAR2,
        p_file_name        IN VARCHAR2,
        p_mime_type        IN VARCHAR2,
        p_file_data        IN BLOB,
        x_return_status   OUT VARCHAR2,
        x_msg_data        OUT VARCHAR2,
        x_document_id     OUT NUMBER
    );
  
  /* =========================================================================
   PROCEDURE Name : GetOrganizationStructure
   Description    : Returns Organization Structure Hierarchy for Employee.
                    Supports lookup by Employee Number, Email Address,
                    or Username.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 18.Feb.2026
   ========================================================================= */

  PROCEDURE GetOrganizationStructure (
                                       p_emp_num        IN VARCHAR2,
                                       p_email          IN VARCHAR2,
                                       p_username       IN VARCHAR2,
                                       x_return_status  OUT VARCHAR2,
                                       x_msg_data       OUT VARCHAR2,
                                       p_recordset      OUT SYS_REFCURSOR
                                     );   
                                     
                                     
  /* =========================================================================
   PROCEDURE Name : GetEmployeeCoordinator
   Description    : Fetch Employee and HR Generalist (Coordinator) details

                    Employee can be identified using Employee Number,
                    Email Address, or Username.

                    Returns result in SYS_REFCURSOR.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 24.Feb.2026
   ========================================================================= */

   PROCEDURE GetEmployeeCoordinator (
                                       p_emp_num       IN VARCHAR2,
                                       p_email         IN VARCHAR2,
                                       p_username      IN VARCHAR2,                                       
                                       x_return_status OUT VARCHAR2,
                                       x_msg_data      OUT VARCHAR2,
                                       p_recordset      OUT SYS_REFCURSOR
                                    );



/* =========================================================================
   PROCEDURE Name : GetLeaveBalance
   Description    : Returns Employee Leave Balance Details including
                    available balance and already taken leave.
                    Supports lookup by Employee Number, Email Address,
                    or Username.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 21.Feb.2026
   ========================================================================= */

  PROCEDURE GetLeaveBalance (
                              p_emp_num        IN VARCHAR2,
                              p_email          IN VARCHAR2,
                              p_username       IN VARCHAR2,
                              x_return_status  OUT VARCHAR2,
                              x_msg_data       OUT VARCHAR2,
                              p_recordset      OUT SYS_REFCURSOR
                            );
                            



/* =========================================================================
     PROCEDURE Name : GetLeaveApprovers
     Description    : Returns Leave Approvers Details before applying leave
                      (based on Supervisor Hierarchy)

     Change History :
     =========================================================================
     Author                    Version     Dated          Details/Revision
     =========================================================================
     Prem Mohammed             1.0         31.Mar.2026    Initial Creation
     ========================================================================= */

  PROCEDURE GetLeaveApprovers (
                                p_emp_num       IN VARCHAR2,
                                p_email         IN VARCHAR2,
                                p_username      IN VARCHAR2,
                                x_return_status OUT VARCHAR2,
                                x_msg_data      OUT VARCHAR2,
                                p_recordset     OUT SYS_REFCURSOR
                              );

/* =========================================================================
   PROCEDURE Name : ValidateLeave
   Description    : Validates Leave before submission.
   Author         : AI
   Version        : 1.0
   Dated          : 19.Jun.2026
   ========================================================================= */

PROCEDURE ValidateLeave (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN  NUMBER,
                        x_return_status     OUT VARCHAR2,
                        x_msg_data          OUT VARCHAR2,
                        p_recordset      OUT SYS_REFCURSOR
                     );

   /* =========================================================================
   PROCEDURE Name : ApplyLeave
   Description    : Applies Leave using Direct Insert method and triggers
                    Workflow for approval.

                    Employee can be identified using Employee Number,
                    Email Address, or Username.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 23.Feb.2026
   ========================================================================= */

PROCEDURE ApplyLeave (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN  NUMBER,
                        x_return_status     OUT VARCHAR2,
                        x_msg_data          OUT VARCHAR2,
                        p_recordset      OUT SYS_REFCURSOR
                     );
                       

  /* =========================================================================
   PROCEDURE Name : GetLeaveRequestApprovers
   Description    : Returns Leave Request Approvers Details including
                    approver information, leave status, and assigned date.
                    Supports lookup by Employee Number, Email Address,
                    or Username along with Leave Request ID.
   Author         : Prem Mohammed
   Version        : 1.0
   Dated          : 22.Feb.2026
   ========================================================================= */

  PROCEDURE GetLeaveRequestApprovers (
                                       p_emp_num           IN VARCHAR2,
                                       p_email             IN VARCHAR2,
                                       p_username          IN VARCHAR2,
                                       p_leave_request_id  IN NUMBER,
                                       x_return_status     OUT VARCHAR2,
                                       x_msg_data          OUT VARCHAR2,
                                       p_recordset         OUT SYS_REFCURSOR
                                     );

  
/* =========================================================================
   PROCEDURE Name : GetLeaveRequestPendingActions
   Description    : Retrieves all 'PENDING' leave requests awaiting approval 
                    from a specific manager. Manager can be identified by 
                    Emp Number, Email, or Username.

   Change History :
   =========================================================================
   Author                    Version      Dated          Details/Revision
   =========================================================================
   Gemini AI                 1.1          03.Apr.2026    Standardized Parameters
   ========================================================================= */

PROCEDURE GetLeaveRequestPendingActions (
    p_emp_num        IN  VARCHAR2 DEFAULT NULL,
    p_email          IN  VARCHAR2 DEFAULT NULL,
    p_username       IN  VARCHAR2 DEFAULT NULL,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
);  
  
                       
   /* =========================================================================
   PROCEDURE Name : ActionLeaveRequest
   Description    : Approves or Rejects a Leave Request. Handles workflow 
                    notification cleanup and base table data management 
                    (deletes the record if rejected).

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed             1.0         27.Mar.2026    Initial Creation
   ========================================================================= */

PROCEDURE ActionLeaveRequest (
                                p_emp_num           IN  VARCHAR2, -- Manager's Identifier
                                p_email             IN  VARCHAR2, -- Manager's Identifier
                                p_username          IN  VARCHAR2, -- Manager's Identifier
                                p_notification_id   IN  NUMBER,   -- Workflow Notification Id (drives resolution)
                                p_action            IN  VARCHAR2, -- 'APPROVE' or 'REJECT'
                                p_comments          IN  VARCHAR2, -- Manager's Comments
                                x_return_status     OUT NOCOPY VARCHAR2,
                                x_msg_data          OUT NOCOPY VARCHAR2,
                                p_recordset         OUT NOCOPY SYS_REFCURSOR
                             );
                             
                             
   /* =========================================================================
   PROCEDURE Name : GetLeaveRequests
   Description    : Retrieves a list of leave requests and their statuses 
                    for a specific employee, optionally filtered by a date range.

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed             1.0         27.Mar.2026    Initial Creation
   ========================================================================= */

PROCEDURE GetLeaveRequests (
                              p_emp_num           IN VARCHAR2,
                              p_email             IN VARCHAR2,
                              p_username          IN VARCHAR2,
                              p_start_date        IN DATE,
                              p_end_date          IN DATE,
                              x_return_status     OUT VARCHAR2,
                              x_msg_data          OUT VARCHAR2,
                              p_recordset         OUT SYS_REFCURSOR
                           );
                           

/* =========================================================================
   PROCEDURE Name : CancelLeaveRequest
   Description    : Cancels leave by aborting workflow, cleaning transaction 
                    tables, and deleting the absence record to restore balance.
   ========================================================================= */
                           
PROCEDURE CancelLeaveRequest (
    p_emp_num               IN VARCHAR2,
    p_email                 IN VARCHAR2,
    p_username              IN VARCHAR2,
    p_absence_attendance_id IN NUMBER,
    p_cancel_comments       IN VARCHAR2,
    x_return_status         OUT VARCHAR2,
    x_msg_data              OUT VARCHAR2,
    p_recordset             OUT SYS_REFCURSOR
);
    
                     
  /* =========================================================================
     PROCEDURE Name : UpdateMaritalStatus
     Description    : Updates Employee Marital Status using HR Transaction API
                      and sends notification to Manager.
  
                      Employee can be identified using Employee Number,
                      Email Address, or Username.
     Author         : Prem Mohammed
     Version        : 1.0
     Dated          : 24.Feb.2026
     ========================================================================= */
  
  PROCEDURE UpdateMaritalStatus (
                                   p_emp_num             IN VARCHAR2,
                                   p_email               IN VARCHAR2,
                                   p_username            IN VARCHAR2,
                                   p_new_marital_status  IN VARCHAR2,
                                   p_document_id         IN NUMBER,
                                   p_effective_date      IN DATE,
                                   x_return_status       OUT VARCHAR2,
                                   x_msg_data            OUT VARCHAR2,
                                   p_recordset           OUT SYS_REFCURSOR
                                );
                                
        
/* =========================================================================
   PROCEDURE Name : ActionMaritalStatus
   Description    : Approve or Reject a pending Marital Status change request.
                    - For APPROVE: Executes the pending transaction.
                    - For REJECT: Closes the transaction without update.

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.0         03.Apr.2026    Initial Creation
   ========================================================================= */

/* =========================================================================
   PROCEDURE Name : ActionMaritalStatus
   Description    : Approve or Reject a pending Marital Status change request.
                    Includes employee identification for security validation.

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.2         03.Apr.2026    Added ID params & Fix 904
   ========================================================================= */

PROCEDURE ActionMaritalStatus
(
   p_notification_id    IN  NUMBER,
   p_action             IN  VARCHAR2,   -- 'APPROVE' or 'REJECT'
   p_comment            IN  VARCHAR2,
   x_return_status      OUT VARCHAR2,
   x_msg_data           OUT VARCHAR2,
   p_recordset          OUT SYS_REFCURSOR
);

/*
PROCEDURE ActionMaritalStatus (
                                 p_emp_num             IN VARCHAR2,
                                 p_email               IN VARCHAR2,
                                 p_username            IN VARCHAR2,
                                 p_transaction_id      IN NUMBER,
                                 p_action              IN VARCHAR2, -- 'APPROVE' or 'REJECT'
                                 p_note                IN VARCHAR2 DEFAULT NULL,
                                 x_return_status       OUT VARCHAR2,
                                 x_msg_data            OUT VARCHAR2,
                                 p_recordset           OUT SYS_REFCURSOR
                              );
 */                             
                              
/* =========================================================================
   PROCEDURE Name : GetMaritalStatusApprovers
   Description    : Check the current status and approver details of a 
                    Marital Status change request.

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.0         03.Apr.2026    Initial Creation
   ========================================================================= */
   
   
PROCEDURE GetMaritalStatusApprovers (
    p_transaction_id   IN  NUMBER   DEFAULT NULL,
    p_notification_id  IN  NUMBER   DEFAULT NULL,
    x_return_status    OUT VARCHAR2,
    x_msg_data         OUT VARCHAR2,
    p_recordset        OUT SYS_REFCURSOR
);

   
   
/*
PROCEDURE GetMaritalStatusApprovers (
                                       p_emp_num             IN VARCHAR2,
                                       p_email               IN VARCHAR2,
                                       p_username            IN VARCHAR2,
                                       p_transaction_id      IN NUMBER,
                                       x_return_status       OUT VARCHAR2,
                                       x_msg_data            OUT VARCHAR2,
                                       p_recordset           OUT SYS_REFCURSOR
                                    );
                                    
*/                                    
/* =========================================================================
   PROCEDURE Name : GetMaritalStatusRequests
   Description    : Retrieve history of Marital Status update requests 
                    for a specific employee with optional date filtering.

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.0         03.Apr.2026    Initial Creation
   ========================================================================= */

PROCEDURE GetMaritalStatusRequests (
                                      p_emp_num             IN VARCHAR2,
                                      p_email               IN VARCHAR2,
                                      p_username            IN VARCHAR2,
                                      p_start_date          IN DATE     DEFAULT NULL,
                                      p_end_date            IN DATE     DEFAULT NULL,
                                      x_return_status       OUT VARCHAR2,
                                      x_msg_data            OUT VARCHAR2,
                                      p_recordset           OUT SYS_REFCURSOR
                                   );
                                    
                                    




PROCEDURE AddDependent (
    p_emp_num         IN VARCHAR2 DEFAULT NULL,
    p_email           IN VARCHAR2 DEFAULT NULL,
    p_username        IN VARCHAR2 DEFAULT NULL,
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR,
    p_first_name      IN VARCHAR2,
    p_last_name       IN VARCHAR2,
    p_gender          IN VARCHAR2,
    p_date_of_birth   IN DATE,
    p_relationship    IN VARCHAR2,
    p_start_date      IN DATE,
    p_civil_id        IN VARCHAR2 DEFAULT NULL,
    p_cid_expiry_date IN DATE DEFAULT NULL,
    p_title           IN VARCHAR2 DEFAULT NULL,
    p_document_id     IN INTEGER
);



PROCEDURE GetApproverDetails (
    p_transaction_id   IN  NUMBER   DEFAULT NULL,
    p_notification_id  IN  NUMBER   DEFAULT NULL,
    x_return_status    OUT VARCHAR2,
    x_msg_data         OUT VARCHAR2,
    p_recordset        OUT SYS_REFCURSOR
); 


PROCEDURE ActionPendingRequests
(
   p_notification_id    IN  NUMBER,
   p_action             IN  VARCHAR2,   -- 'APPROVE' or 'REJECT'
   p_comment            IN  VARCHAR2,
   x_return_status      OUT VARCHAR2,
   x_msg_data           OUT VARCHAR2,
   p_recordset          OUT SYS_REFCURSOR
);

PROCEDURE UpdateDependent (
    p_emp_num             IN VARCHAR2 DEFAULT NULL,
    p_email               IN VARCHAR2 DEFAULT NULL,
    p_username            IN VARCHAR2 DEFAULT NULL,
    dependent_id   IN NUMBER,                    -- dependent's person_id (REQUIRED)
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2,
    p_recordset           OUT SYS_REFCURSOR,
    p_first_name          IN VARCHAR2,
    p_last_name           IN VARCHAR2,
    p_gender              IN VARCHAR2,
    p_date_of_birth       IN DATE,
    p_relationship        IN VARCHAR2,
    p_start_date          IN DATE,
    p_civil_id            IN VARCHAR2 DEFAULT NULL,
    p_cid_expiry_date     IN DATE     DEFAULT NULL,
    p_title               IN VARCHAR2 DEFAULT NULL,
    p_document_id     IN  NUMBER
);
  
  

PROCEDURE DeleteDependent (
    p_emp_num         IN VARCHAR2 DEFAULT NULL,
    p_email           IN VARCHAR2 DEFAULT NULL,
    p_username        IN VARCHAR2 DEFAULT NULL,
    p_dependent_id    IN NUMBER,                 -- dependent's person_id (REQUIRED)
    p_document_id     IN  NUMBER,
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR
);  
  
  
 PROCEDURE UpdateEmpImg (
    p_emp_num        IN  VARCHAR2,
    p_email          IN  VARCHAR2,
    p_username       IN  VARCHAR2,
    p_img            IN  BLOB,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
);

/*
PROCEDURE GetEmployeePendingActions_o1 (
    p_emp_num        IN  VARCHAR2,
    p_email          IN  VARCHAR2,
    p_username       IN  VARCHAR2,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
); */

PROCEDURE GetEmployeePendingActions (
    p_emp_num        IN  VARCHAR2,
    p_email          IN  VARCHAR2,
    p_username       IN  VARCHAR2,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
);
  

PROCEDURE ActionLeaveApproveReject
(
   p_notification_id    IN  NUMBER,
   p_action             IN  VARCHAR2,          -- 'APPROVE' or 'REJECT'
   p_comment            IN  VARCHAR2,
   x_return_status      OUT NOCOPY VARCHAR2,
   x_msg_data           OUT NOCOPY VARCHAR2,
   p_recordset          OUT SYS_REFCURSOR
);  
  
END XXOOREDO_PEOPLE_APPS;