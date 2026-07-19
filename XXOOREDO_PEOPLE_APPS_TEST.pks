CREATE OR REPLACE PACKAGE XXOOREDO_PEOPLE_APPS_TEST AS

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

END XXOOREDO_PEOPLE_APPS_TEST;
