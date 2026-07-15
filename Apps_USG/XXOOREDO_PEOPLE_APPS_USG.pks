create or replace PACKAGE XXOOREDO_PEOPLE_APPS_EXT AS 
  
  /* =========================================================================
   PROCEDURE Name : GetEmergencyContact
   Description    : Returns Employee Emergency Contact Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :
   ========================================================================
   Author                Version    Dated          Details/Revision
   ========================================================================
   Md Sohail Ali         1.0        06.Jun.2026    Initial Creation
   ========================================================================= */
 
 
-- =========================================================================
-- 1. SPEC DECLARATION  (add inside XXOOREDO_PEOPLE_APPS package spec,
--    right after GetEmpDependants)
-- =========================================================================
 
  PROCEDURE GetEmergencyContact (
      p_emp_num         IN  VARCHAR2 DEFAULT NULL,
      p_email           IN  VARCHAR2 DEFAULT NULL,
      p_username        IN  VARCHAR2 DEFAULT NULL,
      x_return_status   OUT VARCHAR2,
      x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR
  );
  
  PROCEDURE UpdateEmergencyContact (
      p_emp_num             IN  VARCHAR2 DEFAULT NULL,
      p_email               IN  VARCHAR2 DEFAULT NULL,
      p_username            IN  VARCHAR2 DEFAULT NULL,
      p_contact_person_id   IN  NUMBER,                    -- emergency contact's person_id (REQUIRED)
      p_first_name          IN  VARCHAR2,
      p_last_name           IN  VARCHAR2,
      p_gender              IN  VARCHAR2,
      p_date_of_birth       IN  DATE,
      p_relationship        IN  VARCHAR2,
      p_start_date          IN  DATE,
      p_civil_id            IN  VARCHAR2 DEFAULT NULL,
      p_cid_expiry_date     IN  DATE     DEFAULT NULL,
      p_title               IN  VARCHAR2 DEFAULT NULL,
      p_primary_flag        IN  VARCHAR2,                  -- 'Y' / 'N' - primary emergency contact flag (NEW)
      p_mobile_number       IN  VARCHAR2,
      p_document_id         IN  NUMBER,
      x_return_status       OUT VARCHAR2,
      x_msg_data            OUT VARCHAR2,
      p_recordset           OUT SYS_REFCURSOR
  );
  
  
   PROCEDURE AddDocumentRecord (
      p_emp_num            IN  VARCHAR2 DEFAULT NULL,
      p_email              IN  VARCHAR2 DEFAULT NULL,
      p_username           IN  VARCHAR2 DEFAULT NULL,
      x_return_status      OUT VARCHAR2,
      x_msg_data           OUT VARCHAR2,
      p_recordset          OUT SYS_REFCURSOR,
      p_country            IN  VARCHAR2 DEFAULT NULL,   -- defaults from type legislation if NULL
      p_document_type_id   IN  NUMBER,
      p_valid_from         IN  DATE,
      p_valid_to           IN  DATE     DEFAULT NULL,
      p_document_number    IN  VARCHAR2,
      p_issued_by          IN  VARCHAR2 DEFAULT NULL,
      p_issued_date        IN  DATE     DEFAULT NULL,
      p_issued_at          IN  VARCHAR2 DEFAULT NULL,
      p_issuing_authority  IN  VARCHAR2 DEFAULT NULL,
      p_document_id        IN  VARCHAR2
  );


PROCEDURE UpdateDocumentRecord (
      p_emp_num            IN  VARCHAR2 DEFAULT NULL,
      p_email              IN  VARCHAR2 DEFAULT NULL,
      p_username           IN  VARCHAR2 DEFAULT NULL,
      x_return_status      OUT VARCHAR2,
      x_msg_data           OUT VARCHAR2,
      p_recordset          OUT SYS_REFCURSOR,
      p_document_record_id   IN  NUMBER,
      p_country            IN  VARCHAR2 DEFAULT NULL,   -- defaults from type legislation if NULL
      p_document_type_id   IN  NUMBER,
      p_valid_from         IN  DATE,
      p_valid_to           IN  DATE     DEFAULT NULL,
      p_document_number    IN  VARCHAR2,
      p_issued_by          IN  VARCHAR2 DEFAULT NULL,
      p_issued_date        IN  DATE     DEFAULT NULL,
      p_issued_at          IN  VARCHAR2 DEFAULT NULL,
      p_issuing_authority  IN  VARCHAR2 DEFAULT NULL,
      p_document_id        IN  VARCHAR2
  );
  
  
  
  PROCEDURE DeleteDocumentRecord (
      p_emp_num            IN  VARCHAR2 DEFAULT NULL,
      p_email              IN  VARCHAR2 DEFAULT NULL,
      p_username           IN  VARCHAR2 DEFAULT NULL,
      x_return_status      OUT VARCHAR2,
      x_msg_data           OUT VARCHAR2,
      p_recordset          OUT SYS_REFCURSOR,
      p_document_record_id   IN  NUMBER      
  );
  
  
  
  PROCEDURE EventRegistration (
      p_emp_num            IN  VARCHAR2 DEFAULT NULL,
      p_email              IN  VARCHAR2 DEFAULT NULL,
      p_username           IN  VARCHAR2 DEFAULT NULL,
      x_return_status      OUT VARCHAR2,
      x_msg_data           OUT VARCHAR2,
      p_recordset          OUT SYS_REFCURSOR,
      p_event_title        IN  VARCHAR2,
      p_event_start_date   IN  DATE,
      p_event_end_date     IN  DATE,
      p_location           IN  VARCHAR2 DEFAULT NULL,   -- Local / International
      p_country_region     IN  VARCHAR2 DEFAULT NULL,
      p_country            IN  VARCHAR2 DEFAULT NULL,
      p_visa_status        IN  VARCHAR2 DEFAULT NULL,
      p_passport_valid_6m  IN  VARCHAR2 DEFAULT NULL,   -- Yes / No
      p_organizer_sponsor  IN  VARCHAR2 DEFAULT NULL,
      p_event_type         IN  VARCHAR2 DEFAULT NULL,   -- Workshop, etc.
      p_dev_plan_flag      IN  VARCHAR2 DEFAULT NULL,   -- Yes / No
      p_justification      IN  VARCHAR2 DEFAULT NULL,
      p_msg                IN  VARCHAR2 DEFAULT NULL
  );
  
  
  PROCEDURE ExtendLeaveUpdate (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN  NUMBER,
                        p_request_id        IN  NUMBER,        -- EXTEND CHANGE: absence_attendance_id to update
                        x_return_status     OUT VARCHAR2,
                        x_msg_data          OUT VARCHAR2,
                        p_recordset      OUT SYS_REFCURSOR
                     );
                     
                     
  PROCEDURE ExtendLeaveGetDetails (
    p_emp_num        IN  VARCHAR2 DEFAULT NULL,
    p_email          IN  VARCHAR2 DEFAULT NULL,
    p_username       IN  VARCHAR2 DEFAULT NULL,
    p_request_id     IN  NUMBER,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
   );
   
   
  PROCEDURE ReturnForCorrectionLeaveUpdate (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN   NUMBER,
                        p_request_id        IN   NUMBER,       -- RFC CHANGE
                        x_return_status     OUT VARCHAR2,
                        x_msg_data          OUT VARCHAR2,
                        p_recordset      OUT SYS_REFCURSOR
                     );
                     
  
  PROCEDURE ReturnForCorrectionLeaveWorkflowReset(
    p_leave_request_id IN NUMBER,
    x_return_status    OUT VARCHAR2,
    x_msg_data         OUT VARCHAR2,
    p_recordset         OUT SYS_REFCURSOR
    );
    
    
    PROCEDURE WorkflowTransferManagerAction (
      p_notification_id IN            NUMBER,
      p_comment         IN            VARCHAR2,
      p_emp_num         IN            VARCHAR2 DEFAULT NULL,
      p_email           IN            VARCHAR2 DEFAULT NULL,
      p_username        IN            VARCHAR2 DEFAULT NULL,
      x_return_status   OUT NOCOPY    VARCHAR2,
      x_msg_data        OUT NOCOPY    VARCHAR2,
      p_recordset       OUT NOCOPY    SYS_REFCURSOR
  );
      
      
  PROCEDURE ActionRejection
  (
      p_notification_id  IN  NUMBER,
      p_action           IN  VARCHAR2,
      p_comment          IN  VARCHAR2,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
  );
  
  
  PROCEDURE DeleteEmergencyContact (
    p_emp_num             IN  VARCHAR2 DEFAULT NULL,
    p_email               IN  VARCHAR2 DEFAULT NULL,
    p_username            IN  VARCHAR2 DEFAULT NULL,
    p_contact_person_id   IN  NUMBER,                    -- emergency contact's person_id to remove (REQUIRED)
    p_document_id         IN  NUMBER,
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2,
    p_recordset           OUT SYS_REFCURSOR
    );
    
    
    PROCEDURE GetAheadApproversDependentUpdate (
        x_return_status  OUT NOCOPY VARCHAR2,
        x_msg_data       OUT NOCOPY VARCHAR2,
        p_recordset      OUT NOCOPY SYS_REFCURSOR
    );

    PROCEDURE GetAheadApproversBasicDetailsUpdate (
        x_return_status  OUT NOCOPY VARCHAR2,
        x_msg_data       OUT NOCOPY VARCHAR2,
        p_recordset      OUT NOCOPY SYS_REFCURSOR
    );
       

END XXOOREDO_PEOPLE_APPS_EXT;