"""Reproducible, fail-closed session changes against the pinned upstream."""
import pathlib
CHANGES = [
  [
    "src/Misc/AppDataController.mm",
    "#import <Foundation/Foundation.h>",
    "#import <Foundation/Foundation.h>\n#import <Security/Security.h>"
  ],
  [
    "src/Misc/AppDataController.mm",
    "@property(nonatomic, retain) NSUserDefaults* user_defaults;\n@end\n\n@implementation AppDataController",
    "@property(nonatomic, retain) NSUserDefaults* user_defaults;\n@property(nonatomic, copy) NSString* h1r0_session_token;\n@end\n\n@implementation AppDataController"
  ],
  [
    "src/Misc/AppDataController.mm",
    "        @\"token\": @\"\",\n",
    ""
  ],
  [
    "src/Misc/AppDataController.mm",
    "-(NSString*)getToken {\n    return [_user_defaults stringForKey:@\"token\"];\n}\n-(void)setToken:(NSString*)token {\n    [_user_defaults setObject:token forKey:@\"token\"];\n}",
    "static NSDictionary* H1R0SessionQuery(void) {\n    return @{\n        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,\n        (__bridge id)kSecAttrService: [NSBundle mainBundle].bundleIdentifier ?: @\"ru.h1r0.ani.personal\",\n        (__bridge id)kSecAttrAccount: @\"anixart-session\"\n    };\n}\nstatic OSStatus H1R0StoreSession(NSString* token) {\n    NSDictionary* query = H1R0SessionQuery();\n    NSData* data = [token dataUsingEncoding:NSUTF8StringEncoding];\n    if (!data) return errSecParam;\n    NSDictionary* values = @{\n        (__bridge id)kSecValueData: data,\n        (__bridge id)kSecAttrAccessible: (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly\n    };\n    OSStatus result = SecItemUpdate((__bridge CFDictionaryRef)query, (__bridge CFDictionaryRef)values);\n    if (result == errSecItemNotFound) {\n        NSMutableDictionary* item = [query mutableCopy];\n        [item addEntriesFromDictionary:values];\n        result = SecItemAdd((__bridge CFDictionaryRef)item, NULL);\n    }\n    return result;\n}\n-(NSString*)getToken {\n    @synchronized(self) {\n        if (self.h1r0_session_token != nil) return self.h1r0_session_token;\n        if ([_user_defaults boolForKey:@\"session_revoked\"]) return @\"\";\n        NSMutableDictionary* query = [H1R0SessionQuery() mutableCopy];\n        query[(__bridge id)kSecReturnData] = @YES;\n        query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;\n        CFTypeRef raw = NULL;\n        OSStatus result = SecItemCopyMatching((__bridge CFDictionaryRef)query, &raw);\n        if (result == errSecSuccess && raw != NULL) {\n            NSData* value = CFBridgingRelease(raw);\n            NSString* token = [[NSString alloc] initWithData:value encoding:NSUTF8StringEncoding];\n            [_user_defaults removeObjectForKey:@\"token\"];\n            return token ?: @\"\";\n        }\n        if (raw != NULL) CFRelease(raw);\n        if (result == errSecItemNotFound) {\n            NSString* legacy = [_user_defaults stringForKey:@\"token\"];\n            if (legacy.length > 0) {\n                OSStatus migrated = H1R0StoreSession(legacy);\n                [_user_defaults removeObjectForKey:@\"token\"];\n                if (migrated == errSecSuccess) return legacy;\n                NSLog(@\"Session migration failed (%d)\", (int)migrated);\n            }\n        }\n        return @\"\";\n    }\n}\n-(void)setToken:(NSString*)token {\n    @synchronized(self) {\n        self.h1r0_session_token = [token copy] ?: @\"\";\n        // If removal or replacement fails, never reopen an old persistent session.\n        [_user_defaults setBool:YES forKey:@\"session_revoked\"];\n        [_user_defaults removeObjectForKey:@\"token\"];\n        if (self.h1r0_session_token.length == 0) {\n            OSStatus deleted = SecItemDelete((__bridge CFDictionaryRef)H1R0SessionQuery());\n            if (deleted != errSecSuccess && deleted != errSecItemNotFound)\n                NSLog(@\"Session deletion failed (%d)\", (int)deleted);\n            return;\n        }\n        OSStatus stored = H1R0StoreSession(self.h1r0_session_token);\n        if (stored == errSecSuccess) [_user_defaults setBool:NO forKey:@\"session_revoked\"];\n        else NSLog(@\"Session persistence failed (%d); session only in memory\", (int)stored);\n    }\n}"
  ],
  [
    "src/Auth/AuthPerformer.mm",
    "    // TODO: don't set token and instead set is_logged_in\n    [data_controller setToken:@\"\"];",
    "    [data_controller setToken:@\"\"];\n    [LibanixartApi sharedInstance].api->set_token(\"\");"
  ]
]

def apply(root):
    root = pathlib.Path(root)
    files = {}
    for rel, old, new in CHANGES:
        p = root / rel
        source = files[p] if p in files else p.read_text(encoding="utf-8")
        if source.count(old) != 1:
            raise ValueError(f"Expected exactly one anchor in {rel}")
        files[p] = source.replace(old, new, 1)
    for p, source in files.items():
        p.write_text(source, encoding="utf-8")
