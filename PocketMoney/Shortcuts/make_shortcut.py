#!/usr/bin/env python3
"""Builds the unsigned "Log payment" Back Tap shortcut.

    python3 make_shortcut.py https://xxxx.supabase.co sb_publishable_... "Log payment unsigned.shortcut"

The database address and public key are filled in. The pm_log_ key is never written into
the file: Shortcuts asks for it when the shortcut is added. iPhones only open signed
shortcut files, and signing needs a Mac signed in to iCloud:

    shortcuts sign --mode anyone --input "Log payment unsigned.shortcut" --output "Log payment.shortcut"
"""
import plistlib, sys, uuid

URL, PUBLIC_KEY, OUT = sys.argv[1].rstrip("/"), sys.argv[2], sys.argv[3]

OBJ = "￼"

def uid():
    return str(uuid.uuid4()).upper()

def out(u, name):
    return {"OutputUUID": u, "Type": "ActionOutput", "OutputName": name}

def attach(u, name):
    return {"Value": out(u, name), "WFSerializationType": "WFTextTokenAttachment"}

def text(s, refs=None):
    """A text field. refs is a list of (uuid, name) for each OBJ in s."""
    ranges, i = {}, 0
    for pos, ch in enumerate(s):
        if ch == OBJ:
            ranges["{%d, 1}" % pos] = out(*refs[i]); i += 1
    v = {"string": s}
    if ranges:
        v["attachmentsByRange"] = ranges
    return {"Value": v, "WFSerializationType": "WFTextTokenString"}

def dictionary(pairs):
    return {"Value": {"WFDictionaryFieldValueItems": [
        {"WFItemType": 0, "WFKey": text(k), "WFValue": v} for k, v in pairs]},
        "WFSerializationType": "WFDictionaryFieldValue"}

def action(ident, params):
    return {"WFWorkflowActionIdentifier": ident, "WFWorkflowActionParameters": params}

shot, ocr, addr, pub, key, post, msg = (uid() for _ in range(7))

def value(u, name, s):
    return action("is.workflow.actions.text", {"UUID": u, "CustomOutputName": name, "WFTextActionText": s})

actions = [
    action("is.workflow.actions.comment", {"WFCommentActionText":
        "Pocket Money: logs the Google Pay receipt on screen. Double-tap the back of your iPhone on a 'Paid to' receipt."}),
    value(addr, "Database address", URL),
    value(pub, "Public key", PUBLIC_KEY),
    value(key, "Log key", ""),
    action("is.workflow.actions.takescreenshot", {"UUID": shot}),
    action("is.workflow.actions.extracttextfromimage", {"UUID": ocr,
        "WFImage": attach(shot, "Screenshot")}),
    action("is.workflow.actions.downloadurl", {
        "UUID": post, "CustomOutputName": "Pocket Money reply",
        "WFURL": text(OBJ + "/rest/v1/rpc/log_receipt", [(addr, "Database address")]),
        "WFHTTPMethod": "POST", "ShowHeaders": True,
        "WFHTTPHeaders": dictionary([
            ("apikey", text(OBJ, [(pub, "Public key")])),
            ("Content-Type", text("application/json"))]),
        "WFHTTPBodyType": "JSON",
        "WFJSONValues": dictionary([
            ("token", text(OBJ, [(key, "Log key")])),
            ("receipt", text(OBJ, [(ocr, "Text from Image")])),
            ("source", text("back_tap"))])}),
    action("is.workflow.actions.getvalueforkey", {"UUID": msg, "WFDictionaryKey": "message",
        "WFInput": attach(post, "Pocket Money reply")}),
    action("is.workflow.actions.notification", {"WFNotificationActionTitle": "Pocket Money",
        "WFNotificationActionBody": text(OBJ, [(msg, "Dictionary Value")]),
        "WFNotificationActionSound": False}),
]

shortcut = {
    "WFWorkflowClientVersion": "2607.0.2",
    "WFWorkflowMinimumClientVersion": 900,
    "WFWorkflowMinimumClientVersionString": "900",
    "WFWorkflowIcon": {"WFWorkflowIconStartColor": 4292093695, "WFWorkflowIconGlyphNumber": 59511},
    "WFWorkflowTypes": [],
    "WFWorkflowInputContentItemClasses": [],
    "WFWorkflowOutputContentItemClasses": [],
    "WFWorkflowHasShortcutInputVariables": False,
    "WFWorkflowImportQuestions": [{
        "ActionIndex": 3, "Category": "Parameter", "ParameterKey": "WFTextActionText", "DefaultValue": "",
        "Text": "Paste your Back Tap key from Pocket Money > Settings > Shortcut and widget (it starts pm_log_)"}],
    "WFWorkflowActions": actions,
}

with open(OUT, "wb") as f:
    plistlib.dump(shortcut, f, fmt=plistlib.FMT_BINARY)
