/**
 * @description : Controller for SoftPhone Adapter
 * @author : Tony
 * @date : 2025-06-05
 * @see : 
 */
public with sharing class KOR_SoftPhoneAdapterController {
	
    /** 
	 * @description get current user CTI information
     * @see  
	 * @return User current user information
	 */
    public User objUserNm {
        get {
            User getUser = [SELECT Id, Name,  KOR_CTI_ID__c, KOR_CTI_Phone__c FROM User WHERE Id = :UserInfo.getUserId()];
            return getUser;
        }
        set;
    }

    /** 
	 * @description get cti hostname
     * @see  
	 * @return String cti hostname
	 */
    public String ctiHostname {
        get {
            return 'devunicef.metahub.co.kr';
        }
        set;
    }
}