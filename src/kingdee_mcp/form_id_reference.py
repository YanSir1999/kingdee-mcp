# Common FormId → 中文名，供 MCP tool docstring 引用；按账套/版本可扩展。
FORM_ID_REFERENCE: dict[str, str] = {
    "BD_MATERIAL": "物料",
    "BD_Customer": "客户",
    "BD_Supplier": "供应商",
    "SAL_SaleOrder": "销售订单",
    "PUR_PurchaseOrder": "采购订单",
    "SUB_SubReqOrder": "委外订单",
    "SUB_ReqChange": "委外订单变更单",
    "STK_InStock": "入库单",
    "STK_OutStock": "出库单",
    "GL_VOUCHER": "凭证",
}
