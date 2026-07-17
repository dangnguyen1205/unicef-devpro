/**
 * @description : interface ultility
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-30-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-30-2025     thanhdang.nguyen@daeunextier.com    created
 */
public without sharing class KOR_IF_UTIL {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    private static final String ERROR_MESSAGE_INTERFACE_MASTER_RECORD_NOT_FOUND     = 'Interface Master record not found!';
    private static final Set<Integer> SUCCESS_STATUS_CODE                           = new Set<Integer>{200, 201};
    private static final String ERROR_STRING                                        = 'ERROR';
    private static final String NO_REQUEST_PARAM_BODY_STRING                        = 'No Request Parameters/Body';
    private static final String NO_RESPONSE_BODY                                    = 'No Response Body';
    private static final Integer MAX_TEXT_LENGTH                                    = 130000;

    private KOR_Interface_Service_Master__c interfaceMasterRecord;

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * constructor
     */
    public KOR_IF_UTIL(String interfaceMasterId) {
        try {
            // retrieve interface master record
            List<KOR_Interface_Service_Master__c> interfaceMasters = [SELECT Id
                                                                        ,KOR_Interface_Name__c
                                                                        ,KOR_Interface_ID__c
                                                                        ,KOR_IN_OUT_Type__c
                                                                        ,KOR_Protocol_Type__c
                                                                        ,KOR_Endpoint__c
                                                                        ,KOR_HTTP_Method_Type__c
                                                                        ,KOR_Content_Type__c
                                                                    FROM KOR_Interface_Service_Master__c
                                                                    WHERE KOR_Interface_ID__c = :interfaceMasterId
                                                                    LIMIT 1];
            if (interfaceMasters.isEmpty()) {
                throw new KOR_IF_UTIL_Exception(ERROR_MESSAGE_INTERFACE_MASTER_RECORD_NOT_FOUND);
            }

            this.interfaceMasterRecord = interfaceMasters[0];
        } catch (KOR_IF_UTIL_Exception e) {
            throw e;
        } catch (Exception e) {
            throw new KOR_IF_UTIL_Exception(e.getMessage(), e);
        }
    }

    /**
     * @description : make callout (application/json)
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-31-2025
     * @param       :
     * @return      : HttpResponse
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-31-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public HttpResponse webCallout(Map<String, String> headers, Map<String, List<String>> parameters, String requestBody, Map<String, List<String>> requestBodyParam, Integer timeout, Boolean isLogged) {
        KOR_InterfaceLogWrapper logWrapperRecord = new KOR_InterfaceLogWrapper();       // log record
        KOR_UTIL_Callout callout = new KOR_UTIL_Callout();
        HttpResponse response = new HttpResponse();

        String responseBody;
        String responseStatus           = 'SUCCESS';
        Integer responseStatusCode      = -1;
        String errorMessage             = '';
        logWrapperRecord.requestDate    = Datetime.now();   // set request time

        try {
            // init Http request
            callout
                .endPoint(this.interfaceMasterRecord.KOR_Endpoint__c)
                .method(this.interfaceMasterRecord.KOR_HTTP_Method_Type__c)
                .timeout(timeout)
                .addHeader(headers)
                .addParameter(parameters)
                .body(requestBody)
                .addParameterBody(requestBodyParam);

            if (!String.isBlank(this.interfaceMasterRecord.KOR_Content_Type__c)) {
                callout.addHeader('Content-Type', this.interfaceMasterRecord.KOR_Content_Type__c);
            }

            // send request
            response                        = callout.send();
            logWrapperRecord.responseDate   = Datetime.now();   // set response time

            responseStatusCode  = response.getStatusCode();
            responseBody        = response.getBody();

            // callout fail
            if (!SUCCESS_STATUS_CODE.contains(responseStatusCode)) {
                responseStatus = ERROR_STRING + ' - ' + response.getStatus();
                errorMessage = responseBody;
            }

        } catch (Exception e) {
            responseStatus = ERROR_STRING;
            errorMessage = e.getMessage() + '. Cause: ' + e.getStackTraceString();
        }

        logWrapperRecord.interfaceServiceMasterId   = this.interfaceMasterRecord.Id;
        logWrapperRecord.interfaceId                = this.interfaceMasterRecord.KOR_Interface_ID__c;

        logWrapperRecord.runTime                    = logWrapperRecord.responseDate != null ? logWrapperRecord.responseDate.getTime() - logWrapperRecord.requestDate.getTime() : null;
        logWrapperRecord.requestParameter           = requestBodyParam != null ?
                                                        setRequestParameter(JSON.serialize(requestBodyParam), parameters)
                                                        :
                                                        setRequestParameter(requestBody, parameters);

        logWrapperRecord.responseParameter          = String.isNotBlank(responseBody) ? responseBody : NO_RESPONSE_BODY;
        logWrapperRecord.errorMessage               = errorMessage;
        logWrapperRecord.runResult                  = responseStatus;

        logWrapperRecord.requestCount               = 1;
        logWrapperRecord.responseCount              = null;
        logWrapperRecord.transactionNo              = '';
        logWrapperRecord.workType                   = '';
        logWrapperRecord.requestType                = this.interfaceMasterRecord.KOR_IN_OUT_Type__c;

        // save callout log
        if (isLogged) {
            insertCalloutLog(logWrapperRecord);
        }

        return response;
    }

    /**
     * @description : make callout (application/json)
     * @author      : Tony
     * @date        : Oct-13-2025
     * @param       :
     * @return      : HttpResponse
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-13-2025     Tony                                created
    */
    public HttpResponse webCallout(Map<String, String> headers, Map<String, List<String>> parameters, String requestBody, Map<String, List<String>> requestBodyParam, Integer timeout, List<KOR_InterfaceLogWrapper> deferredLogs) {
        KOR_InterfaceLogWrapper logWrapperRecord = new KOR_InterfaceLogWrapper();       // log record
        KOR_UTIL_Callout callout = new KOR_UTIL_Callout();
        HttpResponse response = new HttpResponse();

        String responseBody;
        String responseStatus           = 'SUCCESS';
        Integer responseStatusCode      = -1;
        String errorMessage             = '';
        logWrapperRecord.requestDate    = Datetime.now();   // set request time

        try {
            // init Http request
            callout
                .endPoint(this.interfaceMasterRecord.KOR_Endpoint__c)
                .method(this.interfaceMasterRecord.KOR_HTTP_Method_Type__c)
                .timeout(timeout)
                .addHeader(headers)
                .addParameter(parameters)
                .body(requestBody)
                .addParameterBody(requestBodyParam);

            if (!String.isBlank(this.interfaceMasterRecord.KOR_Content_Type__c)) {
                callout.addHeader('Content-Type', this.interfaceMasterRecord.KOR_Content_Type__c);
            }

            // send request
            response                        = callout.send();
            logWrapperRecord.responseDate   = Datetime.now();   // set response time

            responseStatusCode  = response.getStatusCode();
            responseBody        = response.getBody();

            // callout fail
            if (!SUCCESS_STATUS_CODE.contains(responseStatusCode)) {
                responseStatus = ERROR_STRING + ' - ' + response.getStatus();
                errorMessage = responseBody;
            }

        } catch (Exception e) {
            responseStatus = ERROR_STRING;
            errorMessage = e.getMessage() + '. Cause: ' + e.getStackTraceString();
        }

        logWrapperRecord.interfaceServiceMasterId   = this.interfaceMasterRecord.Id;
        logWrapperRecord.interfaceId                = this.interfaceMasterRecord.KOR_Interface_ID__c;

        logWrapperRecord.runTime                    = logWrapperRecord.responseDate != null ? logWrapperRecord.responseDate.getTime() - logWrapperRecord.requestDate.getTime() : null;
        logWrapperRecord.requestParameter           = requestBodyParam != null ?
                                                        setRequestParameter(JSON.serialize(requestBodyParam), parameters)
                                                        :
                                                        setRequestParameter(requestBody, parameters);

        logWrapperRecord.responseParameter          = String.isNotBlank(responseBody) ? responseBody : NO_RESPONSE_BODY;
        logWrapperRecord.errorMessage               = errorMessage;
        logWrapperRecord.runResult                  = responseStatus;

        logWrapperRecord.requestCount               = 1;
        logWrapperRecord.responseCount              = null;
        logWrapperRecord.transactionNo              = '';
        logWrapperRecord.workType                   = '';
        logWrapperRecord.requestType                = this.interfaceMasterRecord.KOR_IN_OUT_Type__c;

        if (deferredLogs != null) {
            deferredLogs.add(logWrapperRecord);
        }

        return response;
    }

    /* ****************************************************************************************************************************************************** */
    /* ******************************************************************* INNER/PRIVATE ******************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * @description : compute request param/body
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-31-2025
     * @param       : String
     * @param       : Map<String, List<String>>
     * @return      : String
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-31-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static String setRequestParameter(String requestBody, Map<String, List<String>> parameters) {
        String bodyString = String.isNotBlank(requestBody) ? requestBody : NO_REQUEST_PARAM_BODY_STRING;
        String parameterJSON = (parameters != null && !parameters.isEmpty()) ? JSON.serialize(parameters) : '';

        // prioritize parameters over requestBody
        return String.isNotBlank(parameterJSON) ? parameterJSON : bodyString;
    }

    /**
     * @description : inser log record
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-31-2025
     * @param       : KOR_InterfaceLogWrapper
     * @return      : Boolean
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-31-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public Boolean insertCalloutLog(KOR_InterfaceLogWrapper logWrapper) {
        KOR_Interface_Service_Log__c interfaceLog = new KOR_Interface_Service_Log__c();

        interfaceLog.KOR_Interface_Service_Master__c    = logWrapper.interfaceServiceMasterId;
        interfaceLog.KOR_Interface_id__c                = logWrapper.interfaceId;

        interfaceLog.KOR_Request_Count__c               = logWrapper.requestCount;
        interfaceLog.KOR_Response_Count__c              = logWrapper.responseCount;
        interfaceLog.KOR_Request_Date__c                = logWrapper.requestDate;
        interfaceLog.KOR_Response_Date__c               = logWrapper.responseDate;

        interfaceLog.KOR_Request_Parameters__c          = logWrapper.requestParameter;
        interfaceLog.KOR_Response_Parameters__c         = trim(logWrapper.responseParameter, MAX_TEXT_LENGTH);
        interfaceLog.KOR_Run_Time__c                    = logWrapper.runTime;

        interfaceLog.KOR_Transaction_No__c              = logWrapper.transactionNo;
        interfaceLog.KOR_Request_Type__c                = logWrapper.requestType;
        interfaceLog.KOR_Work_Type__c                   = logWrapper.workType;

        interfaceLog.KOR_Run_Result__c                  = logWrapper.runResult;
        interfaceLog.KOR_Error_Messages__c              = trim(logWrapper.errorMessage, MAX_TEXT_LENGTH);

        Id logFileId = setLogFile(interfaceLog);
        insert interfaceLog;
        linkFileToLogRecord(logFileId, interfaceLog.Id);

        return true;
    }

    /**
     * trim long text
     */
    private String trim(String longText, Integer maxLength) {
        Boolean isTooLong = longText.length() > maxLength;
        return isTooLong ? longText.substring(0, maxLength) : longText;
    }

    /**
     * link file to log record
     */
    private void linkFileToLogRecord(Id logFileId, Id interfaceLogId) {
        // if file is created
        if (logFileId != null) {
            ContentVersion contentVersion =    [SELECT ContentDocumentId
                                                FROM ContentVersion
                                                WHERE Id = :logFileId
                                                LIMIT 1];

           // link file to log record
           ContentDocumentLink documentLink = new ContentDocumentLink();
           documentLink.LinkedEntityId = interfaceLogId;
           documentLink.ContentDocumentId = contentVersion.ContentDocumentId;

           insert documentLink;
        }
    }

    /**
     * set log request body/params to file
     */
    private Id setLogFile(KOR_Interface_Service_Log__c interfaceLog) {
        Id fileId;

        if (String.isNotBlank(interfaceLog.KOR_Request_Parameters__c) && interfaceLog.KOR_Request_Parameters__c.length() > MAX_TEXT_LENGTH) {
            // create a file
            ContentVersion contentVersion   = new ContentVersion();
            contentVersion.Title            = interfaceMasterRecord.KOR_Interface_Name__c + '_' + Datetime.now().format('yyyy_MM_dd_HH_mm') + '.LOG';
            contentVersion.PathOnClient     = interfaceMasterRecord.KOR_Interface_Name__c + Datetime.now().format('yyyy_MM_dd_HH_mm') + '.LOG';
            contentVersion.VersionData      = Blob.valueOf(interfaceLog.KOR_Request_Parameters__c);

            interfaceLog.KOR_Request_Parameters__c = '';

            insert contentVersion;
            fileId = contentVersion.Id;
        }

        return fileId;
    }


    /**
     * null일경우 s2문자열 반환
    **/
    public static String ifNull(String s1, String s2) {
        String result = s1;
        if (s1 == null || s1 == '') { result = s2; }
        return result;
    }

    /**
     * custom exception
     */
    public class KOR_IF_UTIL_Exception extends Exception {}
}