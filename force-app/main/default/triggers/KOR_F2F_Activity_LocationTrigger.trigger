trigger KOR_F2F_Activity_LocationTrigger on KOR_F2F_Activity_Location__c (after delete, after insert, after undelete, after update,before delete, before insert, before update) {
    npsp.TDTM_Config_API.run(
        Trigger.isBefore,
        Trigger.isAfter,
        Trigger.isInsert,
        Trigger.isUpdate,
        Trigger.isDelete,
        Trigger.isUndelete,
        Trigger.new,
        Trigger.old,
        Schema.SObjectType.KOR_F2F_Activity_Location__c
    );
}