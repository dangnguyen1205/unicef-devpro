/**
 * @description : handler for trigger.KOR_ContactTrigger
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-29-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-29-2025     thanhdang.nguyen@daeunextier.com    created
 */
global with sharing class KOR_ContactTriggerHandler extends npsp.TDTM_RunnableMutable {
    private List<Contact>       newList { get; set; }
    private List<Contact>       oldList { get; set; }
    private Map<Id, Contact>    newMap { get; set; }
    private Map<Id, Contact>    oldMap { get; set; }
    public static Boolean       isRunning = false;
    public static Boolean       isMerging = false;

    private static final String PHONE               = 'Phone';
    private static final String MAIL                = 'Mail';
    private static final String EMAIL               = 'Email';
    // private static final String DATA_RETENTION      = 'Data Retention';
    private static final String OPT_IN              = 'OptIn';
    private static final String OPT_OUT             = 'OptOut';
    private static final String KOR                 = 'KOR';
    private static final String CURRENT             = 'Current';
    private static final String HISTORIC            = 'Historic';
    private static final String TRACK_NAME          = 'Consent Track';

    /**
     * @description : override run() method
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-29-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-29-2025     thanhdang.nguyen@daeunextier.com    created
    */
    global override void run(List<SObject> newList,
                            List<SObject> oldList,
                            npsp.TDTM_Runnable.Action triggerAction,
                            Schema.DescribeSObjectResult objResult,
                            npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.newList = (List<Contact>) newList;
        this.oldList = (List<Contact>) oldList;

        switch on triggerAction {

            // handle before-insert event
            when BeforeInsert {
                // update HasOptedOutOfEmail to the opposite of KOR_Email_Consent__c.
                for (Contact ct : this.newList) {
                    ct.HasOptedOutOfEmail = !ct.KOR_Email_Consent__c;
                }
            }

            // handle before-update event
            when BeforeUpdate {
                updateFieldsWithInverse();
            }

            // handle after-update event
            when AfterUpdate {
                if (isRunning) {
                    return;
                }
                isRunning = true;

                if (isMerging) {
                    updateRelatedContactPointTypeConsents();
                } else {
                    // if the contact is not updated due to the custom merge screen, process tracking ContactPointTypeConsent
                    modifyContactPointTypeConsent();
                }
            }
        }
    }

    /**
     * @description : update HasOptedOutOfEmail to the opposite of KOR_Email_Consent__c.
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Dec-22-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Dec-22-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private void updateFieldsWithInverse() {
        this.oldMap  = new Map<Id, Contact>(this.oldList);
        Set<Contact> contactsToUpdate = new Set<Contact>();

        for (Contact ct : this.newList) {
            Boolean isEmailConsentChanged       = ct.KOR_Email_Consent__c != this.oldMap.get(ct.Id).KOR_Email_Consent__c;
            // Boolean isHasOptedOutOfEmailChanged = ct.HasOptedOutOfEmail != this.oldMap.get(ct.Id).HasOptedOutOfEmail;

            if (isEmailConsentChanged) {
                ct.HasOptedOutOfEmail = !ct.KOR_Email_Consent__c;
            }
        }
    }

    /**
     * @description : create/update child tracking records (ContactPointTypeConsent)
     *                when sescore__Phone_Consent__c, sescore__Mail_Consent__c, KOR_Email_Consent__c change,
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-29-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-29-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private void modifyContactPointTypeConsent() {

        if (isMerging) {
            return;
        }

        this.oldMap  = new Map<Id, Contact>(this.oldList);
        Set<Id> changedContacts                         = new Set<Id>();
        Set<Id> phoneConsentCreateIdSet                 = new Set<Id>();
        Set<Id> mailConsentCreateIdSet                  = new Set<Id>();
        Set<Id> emailConsentCreateIdSet                 = new Set<Id>();
        Set<ContactPointTypeConsent> consentToUpsert    = new Set<ContactPointTypeConsent>();

        // get changed contacts on target fields
        for (Contact ct : this.newList) {
            Contact oldContact = this.oldMap.get(ct.Id);
            Boolean isIndividualIdPopulated = ct.IndividualId != null && oldContact.IndividualId == null;   // let’s assume that when field IndividualId is populated, that means the contact is created

            // when a contact is created, or any of the 3 fields (sescore__Phone_Consent__c, sescore__Mail_Consent__c, KOR_Email_Consent__c) is updated
            Boolean shouldCreatePhoneConsent          = isIndividualIdPopulated || (ct.sescore__Phone_Consent__c    != oldContact.sescore__Phone_Consent__c);
            Boolean shouldCreateMailConsent           = isIndividualIdPopulated || (ct.sescore__Mail_Consent__c     != oldContact.sescore__Mail_Consent__c);
            Boolean shouldCreateEmailConsent          = isIndividualIdPopulated || (ct.KOR_Email_Consent__c        != oldContact.KOR_Email_Consent__c);
            // Boolean shouldCreateEmailConsent          = isIndividualIdPopulated; // sescore__Email_Consent__c changing is handled in another sescore trigger

            changedContacts.add( (shouldCreatePhoneConsent || shouldCreateMailConsent || shouldCreateEmailConsent) ? ct.Id : null);
            phoneConsentCreateIdSet.add(shouldCreatePhoneConsent ? ct.Id : null);
            mailConsentCreateIdSet.add(shouldCreateMailConsent ? ct.Id : null);
            emailConsentCreateIdSet.add(shouldCreateEmailConsent ? ct.Id : null);
        }

        changedContacts.remove(null);
        mailConsentCreateIdSet.remove(null);
        phoneConsentCreateIdSet.remove(null);
        emailConsentCreateIdSet.remove(null);

        // loop through changed contacts if exist
        for (Contact ct :   [SELECT Id
                                ,Name
                                ,IndividualId
                                ,sescore__Channel__c
                                ,sescore__Phone_Consent__c
                                ,sescore__Mail_Consent__c
                                ,KOR_Email_Consent__c
                                ,(
                                    SELECT Id
                                        ,KOR_Status__c
                                        ,sescore__Channel__c
                                    FROM sescore__Contact_Point_Type_Consents__r
                                    WHERE KOR_Status__c = :CURRENT
                                )
                            FROM Contact
                            WHERE Id IN :changedContacts]) {

            Boolean isIndividualIdPopulated = ct.IndividualId != null && this.oldMap.get(ct.Id).IndividualId == null; // let’s assume that when field IndividualId changes, that means the contact is created
            Map<String, ContactPointTypeConsent> childConsentMap = new Map<String, ContactPointTypeConsent>();

            for (ContactPointTypeConsent ctCon : ct.sescore__Contact_Point_Type_Consents__r) {
                childConsentMap.put(ctCon.sescore__Channel__c, ctCon);
            }

            // phone consent change
            if (phoneConsentCreateIdSet.contains(ct.Id)) {
                // create new
                consentToUpsert.add( new ContactPointTypeConsent(
                    sescore__Contact__c     = ct.Id,
                    sescore__Channel__c     = PHONE,
                    PrivacyConsentStatus    = ct.sescore__Phone_Consent__c ? OPT_IN : OPT_OUT,
                    KOR_EffectiveFrom__c    = System.now(),
                    Name                    = TRACK_NAME + ' - ' + ct.Name + ' ' + PHONE,

                    PartyId                 = ct.IndividualId,
                    sescore__Country__c     = KOR,
                    KOR_Status__c           = CURRENT,
                    KOR_Is_Real_Data__c     = true
                ));

                // update latest existing
                if (childConsentMap.containsKey(PHONE) && !isIndividualIdPopulated) {
                    ContactPointTypeConsent latesConsent = childConsentMap.get(PHONE);
                    latesConsent.KOR_Status__c           = HISTORIC;
                    latesConsent.KOR_EffectiveTo__c      = System.now();

                    consentToUpsert.add(latesConsent);

                }
            }

            // mail consent change
            if (mailConsentCreateIdSet.contains(ct.Id)) {
                // create new
                consentToUpsert.add( new ContactPointTypeConsent(
                    sescore__Contact__c     = ct.Id,
                    sescore__Channel__c     = MAIL,
                    PrivacyConsentStatus    = ct.sescore__Mail_Consent__c ? OPT_IN : OPT_OUT,
                    KOR_EffectiveFrom__c    = System.now(),
                    Name                    = TRACK_NAME + ' - ' + ct.Name + ' ' + MAIL,

                    PartyId                 = ct.IndividualId,
                    sescore__Country__c     = KOR,
                    KOR_Status__c           = CURRENT,
                    KOR_Is_Real_Data__c     = true
                ));

                // update latest existing
                if (childConsentMap.containsKey(MAIL) && !isIndividualIdPopulated) {
                    ContactPointTypeConsent latesConsent = childConsentMap.get(MAIL);
                    latesConsent.KOR_Status__c           = HISTORIC;
                    latesConsent.KOR_EffectiveTo__c      = System.now();

                    consentToUpsert.add(latesConsent);

                }
            }

            // email consent change
            if (emailConsentCreateIdSet.contains(ct.Id)) {
                // create new
                consentToUpsert.add( new ContactPointTypeConsent(
                    sescore__Contact__c     = ct.Id,
                    sescore__Channel__c     = EMAIL,
                    PrivacyConsentStatus    = ct.KOR_Email_Consent__c ? OPT_IN : OPT_OUT,
                    KOR_EffectiveFrom__c    = System.now(),
                    Name                    = TRACK_NAME + ' - ' + ct.Name + ' ' + EMAIL,

                    PartyId                 = ct.IndividualId,
                    sescore__Country__c     = KOR,
                    KOR_Status__c           = CURRENT,
                    KOR_Is_Real_Data__c     = true
                ));

                // update latest existing
                if (childConsentMap.containsKey(EMAIL) && !isIndividualIdPopulated) {
                    ContactPointTypeConsent latesConsent = childConsentMap.get(EMAIL);
                    latesConsent.KOR_Status__c           = HISTORIC;
                    latesConsent.KOR_EffectiveTo__c      = System.now();

                    consentToUpsert.add(latesConsent);

                }
            }
        }

        upsert new List<ContactPointTypeConsent>(consentToUpsert);
    }

    /**
     * @description : when multiple contacts are merged, update the related ContactPointTypeConsent records
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Dec-11-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Dec-11-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private void updateRelatedContactPointTypeConsents() {
        // get all related ContactPointTypeConsent of the principal contact including original childs and re-parented childs
        List<ContactPointTypeConsent> contactPointTypeConsents = [SELECT Id
                                                                    ,KOR_EffectiveFrom__c
                                                                    ,PrivacyConsentStatus
                                                                    ,KOR_Status__c
                                                                    ,sescore__Channel__c
                                                                FROM ContactPointTypeConsent
                                                                WHERE sescore__Contact__c = :this.newList[0].Id
                                                                    AND KOR_Status__c = :CURRENT
                                                                ORDER BY KOR_EffectiveFrom__c ASC];

        List<ContactPointTypeConsent> contactPointTypeConsentsToUpdate = new List<ContactPointTypeConsent>();
        List<String> winningConsentFields = this.newList[0].KOR_Winning_Consent_Fields__c != null
                                            ? this.newList[0].KOR_Winning_Consent_Fields__c.split(';')
                                            : new List<String>();
        Map<String, List<ContactPointTypeConsent>> channelToContactPointTypeConsentsMap = new Map<String, List<ContactPointTypeConsent>>();

        Map<String, String> channelToFieldAPIMap = new Map<String, String>();
        channelToFieldAPIMap.put(PHONE, 'sescore__Phone_Consent__c');
        channelToFieldAPIMap.put(MAIL, 'sescore__Mail_Consent__c');
        channelToFieldAPIMap.put(EMAIL, 'KOR_Email_Consent__c');

        for (ContactPointTypeConsent cptc : contactPointTypeConsents) {
            String key = cptc.sescore__Channel__c;

            if (channelToContactPointTypeConsentsMap.containsKey(key)) {
                channelToContactPointTypeConsentsMap.get(key).add(cptc);
            } else {
                channelToContactPointTypeConsentsMap.put(key, new List<ContactPointTypeConsent>{cptc});
            }
        }

        for (String channel : channelToContactPointTypeConsentsMap.keySet()) {
            Boolean preferedValue = (Boolean)this.newList[0].get(channelToFieldAPIMap.get(channel));
            Boolean originalValue = (Boolean)this.oldList[0].get(channelToFieldAPIMap.get(channel));

            // if the value of the fields are the same for all participant contacts,
            if ((preferedValue == originalValue) && !winningConsentFields.contains(channel)) {
                // choose the ContactPointTypeConsent with earliest KOR_EffectiveFrom__c
                ContactPointTypeConsent contactPointTypeConsent = channelToContactPointTypeConsentsMap.get(channel)[0];
                contactPointTypeConsent.KOR_Status__c = HISTORIC;
                contactPointTypeConsentsToUpdate.add(contactPointTypeConsent);

            // if the fields value are different
            } else {
                String loserPrivacyConsentStatus = preferedValue ? OPT_OUT : OPT_IN;
                for (ContactPointTypeConsent cptc : channelToContactPointTypeConsentsMap.get(channel)) {
                    if (cptc.PrivacyConsentStatus == loserPrivacyConsentStatus) {
                        cptc.KOR_Status__c = HISTORIC;
                        contactPointTypeConsentsToUpdate.add(cptc);
                    }
                }
            }
        }

        update contactPointTypeConsentsToUpdate;
    }

}