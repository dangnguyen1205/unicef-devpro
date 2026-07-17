/**
 * @description : controller of lwc.kor_importCampaignMember
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Sep-08-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Sep-08-2025     thanhdang.nguyen@daeunextier.com    created
    1.1     Sep-18-2025     Updated                             Added email and mobile phone validation
 */
public with sharing class KOR_ImportCampaignMemberCtrl {

    @AuraEnabled
    public static Map<String, Object> importCases(String campaignId, String jsonData) {
        try {
            Map<String, Object> importResult = new Map<String, Object>();
            List<RecordType> contactRecordTypes = [
                SELECT Id, DeveloperName
                FROM RecordType
                WHERE SobjectType = 'Contact'
                AND DeveloperName = 'KOR_Donor'
                LIMIT 1
            ];
            Id contactRecordTypeDonor = contactRecordTypes[0].Id;

            List<CaseWrapper> caseWrappers = (List<CaseWrapper>) JSON.deserialize(jsonData, List<CaseWrapper>.class);

            // ✅ First validate all data before processing
            Map<String, SaveResultErrorWrapper> validationErrors = validateCaseWrappers(caseWrappers);
            if (!validationErrors.isEmpty()) {
                importResult.put('isSuccess', false);
                importResult.put('errorsWrapper', validationErrors);
                System.debug(importResult);
                return importResult;
            }

            // Sets to collect keys
            Set<String> contactEmailSet = new Set<String>();
            Set<String> contactBirthDateSet = new Set<String>();

            // Build unique keys for lookup
            for (CaseWrapper cw : caseWrappers) {
                if (String.isNotBlank(cw.Lastname) && String.isNotBlank(cw.MobilePhone) && String.isNotBlank(cw.Email)) {
                    contactEmailSet.add(cw.Lastname + cw.MobilePhone + cw.Email);
                }
                if (String.isNotBlank(cw.Lastname) && String.isNotBlank(cw.MobilePhone) && String.isNotBlank(cw.Birthdate)) {
                    contactBirthDateSet.add(cw.Lastname + cw.MobilePhone + cw.Birthdate);
                }
            }

            // Query existing Contacts
            Map<String, Contact> existingContactMap = new Map<String, Contact>();
            Map<String, Contact> newBirthdateContactMap = new Map<String, Contact>();
            Map<String, Contact> newEmailContactMap = new Map<String, Contact>();

            for (Contact ct : [
                SELECT Id, MobilePhone, LastName, Email, Birthdate, KOR_BirthDate_Search__c, KOR_Email_Search__c
                FROM Contact
                WHERE KOR_BirthDate_Search__c IN :contactBirthDateSet
                OR KOR_Email_Search__c IN :contactEmailSet
                LIMIT 50000
            ]) {
                if (ct.KOR_BirthDate_Search__c != null) {
                    existingContactMap.put(ct.KOR_BirthDate_Search__c, ct);
                }
                if (ct.KOR_Email_Search__c != null) {
                    existingContactMap.put(ct.KOR_Email_Search__c, ct);
                }
            }

            Map<String, SaveResultErrorWrapper> errorsWrapper = new Map<String, SaveResultErrorWrapper>();
            List<Contact> contactsToCreate = new List<Contact>();

            for (CaseWrapper cw : caseWrappers) {
                String emailKey = checkBlank(cw.Lastname) + checkBlank(cw.MobilePhone) + checkBlank(cw.Email);
                String birthKey = checkBlank(cw.Lastname) + checkBlank(cw.MobilePhone) + checkBlank(cw.Birthdate);

                Boolean isContactExist = existingContactMap.containsKey(emailKey) || existingContactMap.containsKey(birthKey)
                                        || newEmailContactMap.containsKey(emailKey) || newBirthdateContactMap.containsKey(birthKey);

                if (!isContactExist) {
                    // Parse birthdate (already validated above)
                    Date parsedBirthdate = Date.valueOf(cw.Birthdate);

                    Contact newCt = new Contact(
                        LastName             = cw.Lastname,
                        Birthdate            = parsedBirthdate,
                        MobilePhone          = cw.MobilePhone,
                        Email                = cw.Email,
                        RecordTypeId         = contactRecordTypeDonor,
                        KOR_Donor_Type__c    = 'IN',
                        KOR_Complaint_Grade__c = 'Level 1'
                    );

                    newEmailContactMap.put(emailKey, newCt);
                    newBirthdateContactMap.put(birthKey, newCt);
                }
            }

            // Save new Contacts
            System.Savepoint savePoint = Database.setSavepoint();
            errorsWrapper = new Map<String, SaveResultErrorWrapper>();
            if (!newBirthdateContactMap.values().isEmpty()) {
                List<Database.SaveResult> saveResults = Database.insert(newBirthdateContactMap.values(), false);
                errorsWrapper = generateErrorsWrapper(saveResults, newBirthdateContactMap.values(), System.Label.kor_reviewErrors);

                if (!errorsWrapper.isEmpty()) {
                    Database.rollback(savePoint);
                    importResult.put('isSuccess', false);
                    importResult.put('errorsWrapper', errorsWrapper);
                    return importResult;
                }
            }

            // Build Cases with linked Contacts
            List<Case> casesToCreate = new List<Case>();
            // Query TM Outbound queue
            List<Group> ownerList = [SELECT Id FROM Group WHERE DeveloperName = 'TM_Outbound'];
            for (CaseWrapper cw : caseWrappers) {

                String emailKey = checkBlank(cw.Lastname)  + checkBlank(cw.MobilePhone) + checkBlank(cw.Email);
                String birthKey = checkBlank(cw.Lastname)  + checkBlank(cw.MobilePhone) + checkBlank(cw.Birthdate);

                Boolean isContactExist = existingContactMap.containsKey(emailKey) || existingContactMap.containsKey(birthKey)
                                         || newEmailContactMap.containsKey(emailKey) || newBirthdateContactMap.containsKey(birthKey);

                Contact relatedCt = null;

                if (existingContactMap.containsKey(birthKey)) {
                    relatedCt = existingContactMap.get(birthKey);
                } else if (existingContactMap.containsKey(emailKey)) {
                    relatedCt = existingContactMap.get(emailKey);
                } else if (newBirthdateContactMap.containsKey(birthKey)) {
                    relatedCt = newBirthdateContactMap.get(birthKey);
                } else if (newEmailContactMap.containsKey(emailKey)) {
                    relatedCt = newEmailContactMap.get(emailKey);
                }

                if (relatedCt != null) {
                    Case cs = new Case();
                    cs.Status                      = 'New';
                    cs.KOR_Consultation_Details__c = 'Excel Upload';
                    cs.sescore__Type__c            = 'TM Outbound';
                    cs.sescore__Source_Channel__c  = 'DL10';
                    cs.Description                 = cw.Description;
                    cs.sescore__Campaign__c        = campaignId;
                    cs.ContactId                   = relatedCt.Id;
                    if (!ownerList.isEmpty()) cs.OwnerId = ownerList[0].Id;

                    casesToCreate.add(cs);
                }
            }

            if (!casesToCreate.isEmpty()) {
                insert casesToCreate;
            }

            importResult.put('isSuccess', true);
            return importResult;

        } catch (DmlException e) {
            System.debug('thanhdang ' + e.getMessage());
            throw new KOR_ImportCampaignMemberCtrlException(e.getDmlMessage(0), e);
        } catch (Exception e) {
            System.debug('thanhdang ' + e.getMessage());
            throw new KOR_ImportCampaignMemberCtrlException(e.getMessage(), e);
        }
    }

    // ✅ New validation method for email and mobile phone
    private static Map<String, SaveResultErrorWrapper> validateCaseWrappers(List<CaseWrapper> caseWrappers) {
        Map<String, SaveResultErrorWrapper> errorsWrapper = new Map<String, SaveResultErrorWrapper>();

        for (CaseWrapper cw : caseWrappers) {
            List<String> messages = new List<String>();
            List<String> fieldNames = new List<String>();

            // Validate Mobile Phone (Required and format)
            if (String.isBlank(cw.MobilePhone)) {
                messages.add('Mobile Phone is required');
                fieldNames.add('MobilePhone');
            } else if (!isValidPhoneNumber(cw.MobilePhone)) {
                messages.add('Mobile Phone must be in format 01X-XXXX-XXXX (e.g., 010-1234-5678)');
                fieldNames.add('MobilePhone');
            }

            // Validate Email (Optional but must be valid format if provided)
            if (String.isNotBlank(cw.Email) && !isValidEmail(cw.Email)) {
                messages.add('Invalid email format');
                fieldNames.add('Email');
            }

            // Validate birthdate format
            if (String.isNotBlank(cw.Birthdate) && !isValidDateFormat(cw.Birthdate)) {
                messages.add('Invalid Birthdate format: ' + cw.Birthdate);
                fieldNames.add('Birthdate');
            }

            // If there are validation errors for this record, add to error map
            if (!messages.isEmpty()) {
                String key = createRowId(cw);
                errorsWrapper.put(key, new SaveResultErrorWrapper(messages, fieldNames, System.Label.kor_reviewErrors));
            }
        }

        return errorsWrapper;
    }

    // Validate phone format: Korean mobile (01X-XXXX-XXXX) or international format
    private static Boolean isValidPhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            return false;
        }

        // If starts with '01', validate as Korean mobile phone
        if (phoneNumber.startsWith('01')) {
            // Korean mobile phone pattern: 01[0-9]{1}-[0-9]{3,4}-[0-9]{4}
            String koreanPhonePattern = '^01[0-9]{1}-[0-9]{3,4}-[0-9]{4}$';
            Pattern phoneRegex = Pattern.compile(koreanPhonePattern);
            Matcher phoneMatcher = phoneRegex.matcher(phoneNumber);

            return phoneMatcher.matches();
        }

        // For non-Korean numbers, validate standard format: digits and hyphens only
        // Must contain at least one digit, can contain hyphens
        String standardPhonePattern = '^[0-9\\-]+$';
        Pattern standardRegex = Pattern.compile(standardPhonePattern);
        Matcher standardMatcher = standardRegex.matcher(phoneNumber);

        // Additional check: must have at least one digit (not just hyphens)
        if (standardMatcher.matches()) {
            // Remove hyphens and check if there are digits remaining
            String digitsOnly = phoneNumber.replaceAll('-', '');
            return digitsOnly.length() > 0;
        }

        return false;
    }

    // ✅ Validate email format
    private static Boolean isValidEmail(String email) {
        if (String.isBlank(email)) {
            return true; // Email is optional
        }

        // Basic email pattern validation
        String emailPattern = '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$';
        Pattern emailRegex = Pattern.compile(emailPattern);
        Matcher emailMatcher = emailRegex.matcher(email);

        return emailMatcher.matches();
    }

    private static Boolean isValidDateFormat(String dateStr) {
        if (String.isBlank(dateStr)) {
            return false;
        }

        // More strict pattern that validates month (01-12) and day (01-31)
        String datePattern = '^\\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$';
        Pattern p = Pattern.compile(datePattern);
        Matcher m = p.matcher(dateStr);

        if (!m.matches()) {
            return false;
        }

        // Still validate with Date.valueOf() for Feb 30, etc.
        try {
            Date.valueOf(dateStr);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    private static String checkBlank(String value) {
        return String.isBlank(value) ? '' : value;
    }

    public static String formatDate(Date inputDate) {
        if (inputDate == null) {
            return '';
        }
        return String.valueOf(inputDate.year()) + '-' +
               String.valueOf(inputDate.month()).leftPad(2, '0') + '-' +
               String.valueOf(inputDate.day()).leftPad(2, '0');
    }

    private static Map<String, SaveResultErrorWrapper> generateErrorsWrapper(List<Database.SaveResult> saveResults, List<Contact> contactsToInsert, String title) {
        Map<String, SaveResultErrorWrapper> errorsWrapper = new Map<String, SaveResultErrorWrapper>();
        List<String> messages;
        List<String> fieldNames;
        String key;

        for (Integer i = 0; i < saveResults.size(); i++) {
            if (!saveResults[i].isSuccess()) {
                Contact correspondContact = contactsToInsert[i];
                key = createRowId(correspondContact);
                messages = new List<String>();
                fieldNames = new List<String>();

                for (Database.Error err : saveResults[i].getErrors()) {
                    messages.add(err.getMessage());
                }

                errorsWrapper.put(key, new SaveResultErrorWrapper(messages, fieldNames, title));
            }
        }
        return errorsWrapper;
    }

    public static String createRowId(CaseWrapper row) {
        List<String> parts = new List<String>();

        parts.add(row.Lastname != null ? row.Lastname.trim() : '');
        parts.add(row.Birthdate != null ? row.Birthdate.trim() : '');
        parts.add(row.MobilePhone != null ? row.MobilePhone.trim() : '');
        parts.add(row.Email != null ? row.Email.trim() : '');

        return String.join(parts, '|');
    }

    public static String createRowId(Contact row) {
        List<String> parts = new List<String>();

        parts.add(row.Lastname != null ? row.Lastname.trim() : '');
        parts.add(row.Birthdate != null ? formatDate(row.Birthdate) : '');
        parts.add(row.MobilePhone != null ? row.MobilePhone.trim() : '');
        parts.add(row.Email != null ? row.Email.trim() : '');

        return String.join(parts, '|');
    }

    public class KOR_ImportCampaignMemberCtrlException extends Exception {}

    public class CaseWrapper {
        public String Lastname;
        public String Birthdate;
        public String MobilePhone;
        public String Email;
        public String Description;
    }

    public class SaveResultErrorWrapper {
        @AuraEnabled public String title;
        @AuraEnabled public List<String> messages;
        @AuraEnabled public List<String> fieldNames;

        public SaveResultErrorWrapper(List<String> errorMessages, List<String> fieldNames, String title) {
            this.title = title;
            this.messages = errorMessages;
            this.fieldNames = fieldNames;
        }

        public SaveResultErrorWrapper(List<String> errorMessages, String title) {
            this.messages = errorMessages;
            this.title = title;
        }
    }
}