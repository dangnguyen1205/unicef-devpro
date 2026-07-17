// trigger KOR_Certificate_Issuance_History on KOR_Certificate_Issuance_History__c (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
//     //new KOR_CertificateIssuanceHistory_tr().run();
// }
trigger KOR_Certificate_Issuance_History on KOR_Certificate_Issuerance_History__c (after delete, after insert, after undelete,after update, before delete, before insert, before update) {
     npsp.TDTM_Config_API.run(Trigger.isBefore,Trigger.isAfter,Trigger.isInsert,Trigger.isUpdate,Trigger.isDelete,Trigger.isUndelete,Trigger.new,Trigger.old,Schema.SObjectType.KOR_Certificate_Issuerance_History__c);
}