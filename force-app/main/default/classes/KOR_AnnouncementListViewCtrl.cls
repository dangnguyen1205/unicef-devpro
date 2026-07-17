/**
 * @description : fieldset service
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Aug-07-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
 */
public with sharing class KOR_AnnouncementListViewCtrl {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    private static final STRING QUERY_STRING  = 'SELECT KOR_Viewed_By__c, Name, KOR_Importance__c, LastModifiedBy.Name, CreatedBy.Name, LastModifiedDate, CreatedDate FROM KOR_CTI_Announcement__c';

    /**
     * get domain url
     */
    public static final String DOMAIN_URL {
        get {
            if (DOMAIN_URL == null) {
                DOMAIN_URL = (IS_COMMUNITY ? [SELECT SecureUrl FROM SiteDetail WHERE DurableId = :Site.getSiteId() LIMIT 1].SecureUrl : Url.getOrgDomainUrl().toExternalForm()) + '/';
            }
            return DOMAIN_URL;
        }
        set;
    }

    /**
     * is the connected environment a site?
     */
    public static final Boolean IS_COMMUNITY {
        get {
            if (IS_COMMUNITY == null) {
                IS_COMMUNITY = String.isNotBlank(Site.getSiteId());
            }
            return IS_COMMUNITY;
        }
        set;
    }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * @description : init data for lwc bundle
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-07-2025
     * @param       : Integer:
     * @param       : Integer:
     * @return      : Map<String, Object>
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static Map<String, Object> initData(Integer limitSize, Integer offset, String orderBy ) {
        try {
            Map<String, Object> settingData = new Map<String, Object>{
                'domain'                        => DOMAIN_URL,
                'username'                      => UserInfo.getUserName(),
                'announcements'                 => queryRecords(limitSize, offset, null, orderBy, null),
                'announcementObjectLabel'       => KOR_CTI_Announcement__c.sObjectType.getDescribe().getLabel(),
                'announcementObjectLabelPlural' => KOR_CTI_Announcement__c.sObjectType.getDescribe().getLabelPlural(),
                'recordTypeInfos'               => getRecordTypeInfos()
            };

            return settingData;
        } catch (Exception e) {
            throw new KOR_AnnouncementListViewCtrlException(e.getMessage(), e);
        }
    }

    /**
     * @description : query KOR_CTI_Announcement__c records
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-07-2025
     * @param       : Integer:
     * @param       : Integer:
     * @param       : String:
     * @return      : List<KOR_CTI_Announcement__c>
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static Map<String, Object> queryRecords(Integer limitSize, Integer offset, String filterCondition, String orderBy, String cursorString) {
        try {
            List<String> queryList = new List<String>{QUERY_STRING};

            if (String.isNotBlank(filterCondition)) {
                queryList.add('WHERE ' + filterCondition);
            }
            if (String.isNotBlank(orderBy)) {
                queryList.add('ORDER BY ' + orderBy);
            }

            String queryString = String.join(queryList, ' ');
            Database.Cursor cursor = cursorString != null
                                ? (Database.Cursor)JSON.deserializeStrict(cursorString, Database.Cursor.Class)
                                : Database.getCursor(queryString);
            Integer totalRecords = cursor.getNumRecords();
            Integer remainRecords = totalRecords - offset;
            Integer numOfRecordsToObtain = remainRecords > limitSize ? limitSize : remainRecords;
            Boolean hasMoreRecords = remainRecords > numOfRecordsToObtain;
            List<KOR_CTI_Announcement__c> records = cursor.fetch(offset, numOfRecordsToObtain);

            return new Map<String, Object> {
                'records'           => records,
                'totalRecords'      => totalRecords,
                'hasMoreRecords'    => hasMoreRecords,
                'cursorString'      => JSON.serialize(cursor)
            };
        } catch (Exception e) {
            throw new KOR_AnnouncementListViewCtrlException(e.getMessage(), e);
        }
    }
    // @AuraEnabled
    // public static List<KOR_CTI_Announcement__c> queryRecords(Integer limitSize, Integer offset, String filterCondition, String orderBy) {
    //     try {
    //         List<String> queryList = new List<String>{QUERY_STRING};

    //         if (String.isNotBlank(filterCondition)) {
    //             queryList.add('WHERE ' + filterCondition);
    //         }
    //         if (String.isNotBlank(orderBy)) {
    //             queryList.add('ORDER BY ' + orderBy);
    //         }
    //         queryList.add('LIMIT 50000');
    //         // queryList.add('LIMIT ' + limitSize);
    //         // queryList.add('OFFSET ' + offset);

    //         return Database.query(String.join(queryList, ' '));
    //     } catch (Exception e) {
    //         throw new KOR_AnnouncementListViewCtrlException(e.getMessage(), e);
    //     }
    // }

    /**
     * @description : delete KOR_CTI_Announcement__c records
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-11-2025
     * @param       : List<String>:
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-11-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static void deleteAnnouncementsById(List<String> recordIdList) {
        try {
            List<KOR_CTI_Announcement__c> announcementsToDelete = [SELECT Id FROM KOR_CTI_Announcement__c WHERE Id IN :recordIdList];
            delete announcementsToDelete;
        } catch (Exception e) {
            throw new KOR_AnnouncementListViewCtrlException(e.getMessage(), e);
        }
    }

    /**
     * @description : get record type of KOR_CTI_Announcement__c
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-13-2025
     * @param       :
     * @return      : List<RecordType>
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-13-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static List<RecordType> getRecordTypeInfos() {
        List<RecordType> recordTypes = [SELECT Id, Description, Name
                                        FROM RecordType
                                        WHERE SObjectType = 'KOR_CTI_Announcement__c'];
        return recordTypes;
    }

    /**
     * custom exception
     */
    public class KOR_AnnouncementListViewCtrlException extends Exception {}
}