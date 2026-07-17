trigger KOR_Send_History on KOR_Send_History__c  (after delete, after insert, after undelete,after update, before delete, before insert, before update)  {
    npsp.TDTM_Config_API.run(Trigger.isBefore,Trigger.isAfter,Trigger.isInsert,Trigger.isUpdate,Trigger.isDelete,Trigger.isUndelete,Trigger.new,Trigger.old,Schema.SObjectType.KOR_Send_History__c);
}