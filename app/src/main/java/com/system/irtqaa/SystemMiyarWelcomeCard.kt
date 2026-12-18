package com.system.irtqaa

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun SystemMiyarWelcomeCard(
    onExplainClick: () -> Unit,
    onTalkClick: () -> Unit,
    selectedGuide: String = "both",
    onGuideSelected: (String) -> Unit = {},
    modifier: Modifier = Modifier
) {
    val world = SystemWorldThemeRuntime.currentWorld ?: SystemWorldKind.MODERN_REALISTIC
    val accent = when (world) {
        SystemWorldKind.MODERN_REALISTIC -> Color(0xFF35D9F2)
        SystemWorldKind.MYTHOLOGY_HISTORY -> Color(0xFFE6B65C)
        SystemWorldKind.FANTASY -> Color(0xFFB69BFF)
        SystemWorldKind.GREED_ISLAND -> Color(0xFF65E6A6)
    }
    val background = when (world) {
        SystemWorldKind.MODERN_REALISTIC -> listOf(Color(0xFF101827), Color(0xFF172B42), Color(0xFF211B36))
        SystemWorldKind.MYTHOLOGY_HISTORY -> listOf(Color(0xFF28170F), Color(0xFF49301B), Color(0xFF21150F))
        SystemWorldKind.FANTASY -> listOf(Color(0xFF100D25), Color(0xFF29234B), Color(0xFF17132F))
        SystemWorldKind.GREED_ISLAND -> listOf(Color(0xFF062019), Color(0xFF123C35), Color(0xFF08251F))
    }

    Column(
        modifier = modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Card(
            modifier = Modifier.fillMaxWidth().heightIn(min = 220.dp, max = 250.dp),
            shape = RoundedCornerShape(24.dp),
            colors = CardDefaults.cardColors(containerColor = Color(0xE6101828)),
            elevation = CardDefaults.cardElevation(defaultElevation = 10.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxSize()
                    .background(Brush.linearGradient(background))
                    .padding(horizontal = 16.dp, vertical = 14.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    verticalArrangement = Arrangement.Center
                ) {
                    Text("مرشدا SYSTEM WORLD", color = accent, fontSize = 18.sp, fontWeight = FontWeight.Black)
                    Spacer(Modifier.height(6.dp))
                    Text("ميار • قائدة نقابة الصيادين", color = Color.White, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                    Text("التسجيل والاختبارات والمهام ومكافآت الصيادين.", color = Color(0xFFD7E2F0), fontSize = 11.sp)
                    Spacer(Modifier.height(5.dp))
                    Text("آدم • قائد برج القوة", color = Color.White, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                    Text("الطوابق والتحديات والرتب والجوائز.", color = Color(0xFFD7E2F0), fontSize = 11.sp)
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Button(
                            onClick = {
                                onGuideSelected("miyar")
                                onExplainClick()
                            },
                            modifier = Modifier.weight(1f),
                            colors = ButtonDefaults.buttonColors(containerColor = accent, contentColor = Color.Black)
                        ) { Text("شرح ميار", fontSize = 12.sp, fontWeight = FontWeight.Bold) }
                        Button(
                            onClick = {
                                onGuideSelected("adam")
                                onTalkClick()
                            },
                            modifier = Modifier.weight(1f),
                            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF18364A), contentColor = accent)
                        ) { Text("شرح آدم", fontSize = 12.sp, fontWeight = FontWeight.Bold) }
                    }
                }
            }
        }

        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(20.dp),
            colors = CardDefaults.cardColors(containerColor = Color(0xE6101828)),
            elevation = CardDefaults.cardElevation(defaultElevation = 8.dp)
        ) {
            Column(Modifier.padding(12.dp)) {
                Text(
                    when (selectedGuide) {
                        "miyar" -> "عرض ميار ثلاثي الأبعاد"
                        "adam" -> "عرض آدم ثلاثي الأبعاد"
                        else -> "معرض الشخصيات ثلاثي الأبعاد"
                    },
                    color = accent,
                    fontSize = 17.sp,
                    fontWeight = FontWeight.Black
                )
                Spacer(Modifier.height(3.dp))
                Text(
                    "8 شخصيات NPC من العوالم الأربعة، مع عرض ميار وآدم. نفس قاعدتي GLB المعتمدتين.",
                    color = Color(0xFFD7E2F0),
                    fontSize = 11.sp
                )
                Spacer(Modifier.height(8.dp))
                Box(
                    modifier = Modifier.fillMaxWidth().height(310.dp),
                    contentAlignment = Alignment.Center
                ) {
                    SystemNPCShowcase3DPreview(
                        modifier = Modifier.fillMaxSize(),
                        guideFocus = selectedGuide
                    )
                }
            }
        }
    }
}
