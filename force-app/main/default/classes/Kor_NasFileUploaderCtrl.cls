/**
 * @description : controller for LWC.kor_nasFileUploaderCtrl
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Aug-27-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Aug-27-2025     thanhdang.nguyen@daeunextier.com    created
 */
public without sharing class Kor_NasFileUploaderCtrl {
    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    private static final String IF_NAS_001_CREATE_FILE_ON_NAS_DEV = 'IF_NAS_001_CREATE_FILE_ON_NAS_DEV'; // Create file on NAS
    private static final String BASE_FILE_PATH = '/homes/callcenter/automon';

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * @description : create file on NAS
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-27-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-27-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static Map<String, Object> createFileOnNAS(String fileName, String fileContentBase64) {
        try {
            String formattedCurrentDate = getFormattedDateString('yyyyMMdd');  // format current date as 'yyyyMMdd'
            String filePath = '/test/' + formattedCurrentDate;

            Map<String, Object> processResult = new Map<String, Object>{
                'isSuccess'     => true,
                'message'       => '',
                'filePath'       => filePath,
                'fileName'       => fileName
            };

            RequestWrapper requestWrapper = new RequestWrapper();
            requestWrapper.filePath      = BASE_FILE_PATH + filePath;
            requestWrapper.fileContent   = fileContentBase64;
            requestWrapper.fileName      = fileName;

            // make callout
            HttpResponse response = new KOR_IF_UTIL(IF_NAS_001_CREATE_FILE_ON_NAS_DEV).webCallout(null, null, JSON.serialize(requestWrapper), null, 110000, true);

            // callout fail
            if (response.getStatusCode() != 200) {
                processResult.put('isSuccess', false);
                processResult.put('message', response.getBody());

            // callout success
            } else {
                // deserialize response
                ResponseWrapper responseWrapper = (ResponseWrapper) JSON.deserialize(response.getBody(), ResponseWrapper.class);
                processResult.put('isSuccess', responseWrapper.result == 'success');
                processResult.put('message', responseWrapper.errorMessage);
            }

            return processResult;
        } catch (Exception e) {
            throw new Kor_NasFileUploaderCtrlException(e.getMessage(), e);
        }
    }

    /**
     * @description : format current date
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-27-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-27-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static String getFormattedDateString(String formattedString) {
        String formattedDateString = Datetime.now().format(formattedString, UserInfo.getTimeZone().toString());
        return formattedDateString;
    }

    /* ****************************************************************************************************************************************************** */
    /* ******************************************************************** INNER CLASS ********************************************************************* */
    /* ****************************************************************************************************************************************************** */

    /**
     * custom exception
     */
    public class Kor_NasFileUploaderCtrlException extends Exception {}

    /**
     * request wrapper
     */
    public class RequestWrapper {
        public String filePath;
        public String fileContent;
        public String fileName;
    }

    /**
     * response wrapper
     */
    public class ResponseWrapper {
        public String result;
        public String errorMessage;
    }
}