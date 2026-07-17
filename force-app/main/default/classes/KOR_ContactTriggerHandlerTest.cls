@isTest
private class KOR_ContactTriggerHandlerTest {

    private static final String PHONE_CHANNEL = 'Phone';
    private static final String MAIL_CHANNEL  = 'Mail';
    private static final String EMAIL_CHANNEL = 'Email';
    private static final String CURRENT_STATUS = 'Current';
    private static final String HISTORIC_STATUS = 'Historic';
    private static final String OPT_IN = 'OptIn';
    private static final String OPT_OUT = 'OptOut';

    @TestSetup
    static void setup() {
        // Create Individual record (required for ContactPointTypeConsent PartyId)
        Individual ind = new Individual(LastName = 'Test Individual');
        insert ind;

         // Insert NPSP Trigger Handler configuration
        npsp__Trigger_Handler__c triggerHandler = new npsp__Trigger_Handler__c(
            npsp__Class__c = 'KOR_ContactTriggerHandler',
            npsp__Active__c = true,
            npsp__Load_Order__c = 1,
            npsp__Trigger_Action__c = 'BeforeInsert;BeforeUpdate;AfterUpdate',
            npsp__Object__c = 'Contact',
            npsp__User_Managed__c = true
        );
        insert triggerHandler;

        // Create test Contacts with IndividualId populated
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 5; i++) {
            contacts.add(new Contact(
                LastName = 'Test Donor ' + i,
                IndividualId = ind.Id,
                MobilePhone = '010-1234-1234',
                sescore__Phone_Consent__c = true,
                sescore__Mail_Consent__c = false,
                KOR_Email_Consent__c = true
            ));
        }
        insert contacts;

        // Create initial CURRENT ContactPointTypeConsent records for each Contact and each channel
        List<ContactPointTypeConsent> cptcs = new List<ContactPointTypeConsent>();
        Datetime effectiveFrom = Datetime.now().addDays(-10); // Older date to simulate existing consent

        for (Contact c : contacts) {
            // Phone - OptIn
            cptcs.add(new ContactPointTypeConsent(
                sescore__Contact__c     = c.Id,
                PartyId                 = ind.Id,
                sescore__Channel__c     = PHONE_CHANNEL,
                PrivacyConsentStatus    = OPT_IN,
                KOR_EffectiveFrom__c    = effectiveFrom,
                KOR_Status__c           = CURRENT_STATUS,
                Name                    = 'Consent Track - ' + c.LastName + ' Phone',
                sescore__Country__c     = 'KOR',
                KOR_Is_Real_Data__c     = true
            ));

            // Mail - OptOut
            cptcs.add(new ContactPointTypeConsent(
                sescore__Contact__c     = c.Id,
                PartyId                 = ind.Id,
                sescore__Channel__c     = MAIL_CHANNEL,
                PrivacyConsentStatus    = OPT_OUT,
                KOR_EffectiveFrom__c    = effectiveFrom,
                KOR_Status__c           = CURRENT_STATUS,
                Name                    = 'Consent Track - ' + c.LastName + ' Mail',
                sescore__Country__c     = 'KOR',
                KOR_Is_Real_Data__c     = true
            ));

            // Email - OptIn
            cptcs.add(new ContactPointTypeConsent(
                sescore__Contact__c     = c.Id,
                PartyId                 = ind.Id,
                sescore__Channel__c     = EMAIL_CHANNEL,
                PrivacyConsentStatus    = OPT_IN,
                KOR_EffectiveFrom__c    = effectiveFrom,
                KOR_Status__c           = CURRENT_STATUS,
                Name                    = 'Consent Track - ' + c.LastName + ' Email',
                sescore__Country__c     = 'KOR',
                KOR_Is_Real_Data__c     = true
            ));
        }
        insert cptcs;
    }

    /**
     * Test Before Insert: HasOptedOutOfEmail should be inverse of KOR_Email_Consent__c
     */
    @isTest
    static void testBeforeInsert_InverseEmailOptOut() {
        Individual ind = [SELECT Id FROM Individual LIMIT 1];

        List<Contact> newContacts = new List<Contact>{
            new Contact(LastName = 'Insert True',  IndividualId = ind.Id, KOR_Email_Consent__c = true),
            new Contact(LastName = 'Insert False', IndividualId = ind.Id, KOR_Email_Consent__c = false)
        };

        Test.startTest();
        insert newContacts;
        Test.stopTest();

        for (Contact c : [SELECT HasOptedOutOfEmail, KOR_Email_Consent__c FROM Contact WHERE Id IN :newContacts]) {
            if (c.KOR_Email_Consent__c == true) {
                System.assertEquals(false, c.HasOptedOutOfEmail, 'Opt-in should set HasOptedOutOfEmail = false');
            } else if (c.KOR_Email_Consent__c == false) {
                System.assertEquals(true, c.HasOptedOutOfEmail, 'Opt-out should set HasOptedOutOfEmail = true');
            }
        }
    }

    /**
     * Test Before Update: HasOptedOutOfEmail updated only when KOR_Email_Consent__c changes
     */
    @isTest
    static void testBeforeUpdate_InverseEmailOptOutOnChange() {
        Contact c = [SELECT Id, KOR_Email_Consent__c, HasOptedOutOfEmail FROM Contact LIMIT 1];
        c.KOR_Email_Consent__c = !c.KOR_Email_Consent__c; // Flip value

        Test.startTest();
        update c;
        Test.stopTest();

        Contact updated = [SELECT HasOptedOutOfEmail, KOR_Email_Consent__c FROM Contact WHERE Id = :c.Id];
        System.assertEquals(!updated.KOR_Email_Consent__c, updated.HasOptedOutOfEmail,
            'HasOptedOutOfEmail should be inverse after consent change');
    }

    /**
     * Test After Update (normal): Creates/updates ContactPointTypeConsent for Phone, Mail, Email
     */
    @isTest
    static void testAfterUpdate_NormalFlow_CreateAndHistoricizeCPTC() {
        Contact c = [SELECT Id, sescore__Phone_Consent__c, sescore__Mail_Consent__c, KOR_Email_Consent__c FROM Contact LIMIT 1];

        // Change all three consent fields
        c.sescore__Phone_Consent__c = !c.sescore__Phone_Consent__c;
        c.sescore__Mail_Consent__c  = !c.sescore__Mail_Consent__c;
        c.KOR_Email_Consent__c      = !c.KOR_Email_Consent__c;

        Test.startTest();
        update c;
        Test.stopTest();

        List<ContactPointTypeConsent> cptcs = [
            SELECT sescore__Channel__c, PrivacyConsentStatus, KOR_Status__c
            FROM ContactPointTypeConsent
            WHERE sescore__Contact__c = :c.Id
            ORDER BY sescore__Channel__c, KOR_EffectiveFrom__c
        ];

        System.assertEquals(6, cptcs.size(), 'Should have 3 new Current + 3 old Historic records');

        // Verify one new Current per channel
        Set<String> currentChannels = new Set<String>();
        Set<String> historicChannels = new Set<String>();
        for (ContactPointTypeConsent cptc : cptcs) {
            if (cptc.KOR_Status__c == CURRENT_STATUS) {
                currentChannels.add(cptc.sescore__Channel__c);
            } else if (cptc.KOR_Status__c == HISTORIC_STATUS) {
                historicChannels.add(cptc.sescore__Channel__c);
            }
        }

        System.assert(currentChannels.contains(PHONE_CHANNEL));
        System.assert(currentChannels.contains(MAIL_CHANNEL));
        System.assert(currentChannels.contains(EMAIL_CHANNEL));
        System.assert(historicChannels.contains(PHONE_CHANNEL));
        System.assert(historicChannels.contains(MAIL_CHANNEL));
        System.assert(historicChannels.contains(EMAIL_CHANNEL));
    }

    /**
     * Test After Update with isMerging = true: Updates related CPTC based on winning consent fields
     */
    @isTest
    static void testAfterUpdate_MergeScenario_UpdateWinningCPTC() {
        Contact master = [SELECT Id FROM Contact LIMIT 1];

        // Simulate merge: set winning fields and flag
        KOR_ContactTriggerHandler.isMerging = true;
        master.KOR_Winning_Consent_Fields__c = 'sescore__Phone_Consent__c;KOR_Email_Consent__c'; // Phone & Email win
        master.sescore__Phone_Consent__c = true;
        master.KOR_Email_Consent__c = true;
        master.sescore__Mail_Consent__c = false; // Mail loses

        Test.startTest();
        update master;
        Test.stopTest();

        List<ContactPointTypeConsent> cptcs = [
            SELECT sescore__Channel__c, PrivacyConsentStatus, KOR_Status__c
            FROM ContactPointTypeConsent
            WHERE sescore__Contact__c = :master.Id
        ];

        // Mail consent should be historicized (loser)
        Boolean mailHistoricized = false;
        for (ContactPointTypeConsent cptc : cptcs) {
            if (cptc.sescore__Channel__c == MAIL_CHANNEL && cptc.KOR_Status__c == HISTORIC_STATUS) {
                mailHistoricized = true;
            }
        }
        System.assert(mailHistoricized, 'Losing consent channel (Mail) should be set to Historic during merge');
    }

    @isTest
    static void testAfterUpdate_MergeScenario_UpdateWinningCPTC_2() {
        Contact master = [SELECT Id FROM Contact LIMIT 1];

        // Simulate merge: set winning fields and flag
        KOR_ContactTriggerHandler.isMerging = true;
        master.KOR_Winning_Consent_Fields__c = 'sescore__Phone_Consent__c;KOR_Email_Consent__c'; // Phone & Email win
        master.sescore__Phone_Consent__c = false;
        master.KOR_Email_Consent__c = false;
        master.sescore__Mail_Consent__c = false; // Mail loses

        Test.startTest();
        update master;
        Test.stopTest();

        List<ContactPointTypeConsent> cptcs = [
            SELECT sescore__Channel__c, PrivacyConsentStatus, KOR_Status__c
            FROM ContactPointTypeConsent
            WHERE sescore__Contact__c = :master.Id
        ];

        // Mail consent should be historicized (loser)
        Boolean mailHistoricized = false;
        for (ContactPointTypeConsent cptc : cptcs) {
            if (cptc.sescore__Channel__c == MAIL_CHANNEL && cptc.KOR_Status__c == HISTORIC_STATUS) {
                mailHistoricized = true;
            }
        }
        System.assert(mailHistoricized, 'Losing consent channel (Mail) should be set to Historic during merge');
    }

    /**
     * Test prevention of recursion via isRunning flag
     */
    @isTest
    static void testRecursionPrevention() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        KOR_ContactTriggerHandler.isRunning = true; // Force recursion block

        Test.startTest();
        update c; // Should not trigger modifyContactPointTypeConsent()
        Test.stopTest();

        // No new CPTC should be created
        Integer cptcCount = [SELECT COUNT() FROM ContactPointTypeConsent WHERE sescore__Contact__c = :c.Id];
        System.assert(cptcCount <= 3, 'No additional CPTC records should be created when isRunning = true');
    }
}